// ==========================================
// llama.cpp 引擎（App 0.8）
// ==========================================
// libllama.so 由 llama_flutter_android 0.2.6 編譯並打包：它內附的 llama.cpp 以 -march=armv8-a+crc 編譯，
// Snapdragon 662 這類 ARMv8.0 CPU 也能跑。但不使用它的 JNI 介面：
//   - 它把每個 token 各自做 UTF-8 檢查，被拆成兩個 token 的中文字會變成 U+FFFD。Qwen2.5 的詞表沒有
//     單獨收錄潰、瘍、銅、薊、殼等字，知識庫約 4.8% 的中文字會壞掉（「潰瘍病」只剩「病」看得懂）
//   - 沒有斷詞 API，prompt 預算只能用字數猜
//   - 每次生成都把 prompt 接在 KV cache 後面、不比對共同前綴，追問必須清空重算整段 prompt
// 這裡在執行時以 dlopen 取得同一份 libllama.so 的函式（標頭檔也來自同一份原始碼，結構一致），自己處理這三件事。
//
// 由 LlamaBridge.kt 呼叫：載入、斷詞、生成都在它的單一背景執行緒依序執行；
// nativeStop／nativeResetStop 只改旗標，可以從任何執行緒呼叫。

#include <android/log.h>
#include <dlfcn.h>
#include <jni.h>

#include <algorithm>
#include <atomic>
#include <chrono>
#include <mutex>
#include <string>
#include <vector>

#include "llama.h"

namespace {

#define LOGI(...) __android_log_print(ANDROID_LOG_INFO, "OneLeafLlama", __VA_ARGS__)
#define LOGE(...) __android_log_print(ANDROID_LOG_ERROR, "OneLeafLlama", __VA_ARGS__)

// 用到的 llama.cpp 函式。以 decltype 取型別只需要 llama.h 的宣告，連結時不依賴 libllama.so
#define LLAMA_FUNCTIONS(X)                \
    X(llama_backend_init)                 \
    X(llama_print_system_info)            \
    X(llama_model_default_params)         \
    X(llama_context_default_params)       \
    X(llama_model_load_from_file)         \
    X(llama_model_free)                   \
    X(llama_init_from_model)              \
    X(llama_free)                         \
    X(llama_model_get_vocab)              \
    X(llama_n_ctx)                        \
    X(llama_get_memory)                   \
    X(llama_memory_clear)                 \
    X(llama_memory_seq_rm)                \
    X(llama_tokenize)                     \
    X(llama_token_to_piece)               \
    X(llama_vocab_is_eog)                 \
    X(llama_batch_get_one)                \
    X(llama_decode)                       \
    X(llama_sampler_chain_default_params) \
    X(llama_sampler_chain_init)           \
    X(llama_sampler_chain_add)            \
    X(llama_sampler_init_penalties)       \
    X(llama_sampler_init_top_k)           \
    X(llama_sampler_init_top_p)           \
    X(llama_sampler_init_min_p)           \
    X(llama_sampler_init_temp)            \
    X(llama_sampler_init_dist)            \
    X(llama_sampler_accept)               \
    X(llama_sampler_sample)               \
    X(llama_sampler_free)

#define DECLARE_POINTER(name) decltype(&::name) p_##name = nullptr;
LLAMA_FUNCTIONS(DECLARE_POINTER)
#undef DECLARE_POINTER

// 停止原因，與 lib/llm_engine.dart 的 LlamaCppBackend 對應
enum StopReason : jlong { kLimit = 0, kEndOfText = 1, kStopWord = 2, kAborted = 3 };

constexpr int kAbortedCode = -1;
constexpr int kFailedCode = -2;

std::mutex g_mutex;
std::atomic<bool> g_stop{false};
bool g_bound = false;
llama_model* g_model = nullptr;
llama_context* g_ctx = nullptr;
const llama_vocab* g_vocab = nullptr;
std::vector<llama_token> g_cache;  // 目前在 KV cache（序列 0）裡的 token，依位置排列

void throwRuntime(JNIEnv* env, const std::string& message) {
    LOGE("%s", message.c_str());
    env->ThrowNew(env->FindClass("java/lang/RuntimeException"), message.c_str());
}

bool bindLlama(JNIEnv* env) {
    if (g_bound) return true;
    // LlamaBridge 已先 System.loadLibrary("llama")，這裡拿到的是同一份。
    // 不可用 RTLD_GLOBAL：fllama 的原生函式庫內含另一版 ggml，符號被搶走會混用兩版而當掉
    void* lib = dlopen("libllama.so", RTLD_NOW | RTLD_LOCAL);
    if (lib == nullptr) {
        const char* error = dlerror();
        throwRuntime(env, std::string("無法載入 libllama.so：") + (error ? error : "未知原因"));
        return false;
    }
#define LOAD_POINTER(name)                                               \
    p_##name = reinterpret_cast<decltype(p_##name)>(dlsym(lib, #name)); \
    if (p_##name == nullptr) {                                           \
        throwRuntime(env, "libllama.so 缺少函式 " #name);                \
        return false;                                                    \
    }
    LLAMA_FUNCTIONS(LOAD_POINTER)
#undef LOAD_POINTER
    p_llama_backend_init();
    g_bound = true;
    return true;
}

void freeModel() {
    if (g_ctx != nullptr) p_llama_free(g_ctx);
    if (g_model != nullptr) p_llama_model_free(g_model);
    g_ctx = nullptr;
    g_model = nullptr;
    g_vocab = nullptr;
    g_cache.clear();
}

// 文字一律以 UTF-8 位元組陣列進出：JNI 的 GetStringUTFChars／NewStringUTF 用的是 modified UTF-8，
// 遇到 emoji 等 BMP 以外的字元會與標準 UTF-8 不同
std::string toString(JNIEnv* env, jbyteArray bytes) {
    const jsize n = env->GetArrayLength(bytes);
    std::string s(static_cast<size_t>(n), '\0');
    env->GetByteArrayRegion(bytes, 0, n, reinterpret_cast<jbyte*>(s.data()));
    return s;
}

jbyteArray toBytes(JNIEnv* env, const std::string& s) {
    const auto n = static_cast<jsize>(s.size());
    jbyteArray bytes = env->NewByteArray(n);
    env->SetByteArrayRegion(bytes, 0, n, reinterpret_cast<const jbyte*>(s.data()));
    return bytes;
}

// 與 fllama 相同：加上模型規定的特殊 token（Qwen 沒有 BOS），並把 <|im_start|> 等標記斷成特殊 token
std::vector<llama_token> tokenize(const std::string& text) {
    const auto length = static_cast<int32_t>(text.size());
    const int32_t needed = -p_llama_tokenize(g_vocab, text.data(), length, nullptr, 0, true, true);
    std::vector<llama_token> tokens(static_cast<size_t>(std::max(needed, 0)));
    if (!tokens.empty()) {
        const int32_t n = p_llama_tokenize(g_vocab, text.data(), length, tokens.data(),
                                           static_cast<int32_t>(tokens.size()), true, true);
        tokens.resize(static_cast<size_t>(std::max(n, 0)));
    }
    return tokens;
}

std::string tokenPiece(llama_token token) {
    char buffer[64];
    const int32_t n = p_llama_token_to_piece(g_vocab, token, buffer, sizeof(buffer), 0, true);
    if (n >= 0) return {buffer, static_cast<size_t>(n)};
    std::string piece(static_cast<size_t>(-n), '\0');
    p_llama_token_to_piece(g_vocab, token, piece.data(), -n, 0, true);
    return piece;
}

// s 開頭有幾個位元組是完整的 UTF-8 字元；結尾還沒收完的字元留到下一個 token 補齊。
// 不合法的位元組不會被補齊，照樣算進去，由 Kotlin 解碼時換成 U+FFFD，避免一直卡在緩衝區
size_t completeUtf8Length(const std::string& s) {
    size_t i = 0;
    while (i < s.size()) {
        const auto c = static_cast<unsigned char>(s[i]);
        const size_t length = c < 0x80 ? 1 : (c >> 5) == 0x6 ? 2 : (c >> 4) == 0xE ? 3 : (c >> 3) == 0x1E ? 4 : 1;
        if (i + length > s.size()) break;
        i += length;
    }
    return i;
}

// 讓 KV cache 的內容變成 tokens：保留與上一次相同的開頭（system prompt、上一輪的問答），只計算後面不同的部分。
// 回傳沿用的 token 數；中止或失敗時回傳負值並清空 KV cache
int prefill(const std::vector<llama_token>& tokens) {
    llama_memory_t memory = p_llama_get_memory(g_ctx);
    size_t keep = 0;
    while (keep < g_cache.size() && keep < tokens.size() && g_cache[keep] == tokens[keep]) keep++;
    if (keep == tokens.size() && keep > 0) keep--;  // 最後一個 token 一定要重算，取樣才有 logits
    if (!p_llama_memory_seq_rm(memory, 0, static_cast<llama_pos>(keep), -1)) {
        p_llama_memory_clear(memory, true);
        keep = 0;
    }
    g_cache.resize(keep);
    const size_t batchSize = p_llama_n_ctx(g_ctx);  // 載入時 n_batch 設成與 context 相同
    for (size_t i = keep; i < tokens.size(); i += batchSize) {
        const size_t n = std::min(batchSize, tokens.size() - i);
        // 沒有指定位置時，llama.cpp 接在 KV cache 的最後一個位置之後
        const int32_t result = p_llama_decode(
            g_ctx, p_llama_batch_get_one(const_cast<llama_token*>(tokens.data() + i), static_cast<int32_t>(n)));
        if (result != 0) {
            p_llama_memory_clear(memory, true);
            g_cache.clear();
            if (g_stop) return kAbortedCode;
            LOGE("llama_decode 失敗：%d", result);
            return kFailedCode;
        }
        g_cache.insert(g_cache.end(), tokens.begin() + static_cast<std::ptrdiff_t>(i),
                       tokens.begin() + static_cast<std::ptrdiff_t>(i + n));
    }
    return static_cast<int>(keep);
}

jlong millisecondsBetween(std::chrono::steady_clock::time_point from, std::chrono::steady_clock::time_point to) {
    return std::chrono::duration_cast<std::chrono::milliseconds>(to - from).count();
}

jstring nativeLoad(JNIEnv* env, jobject, jstring path, jint contextSize, jint threads) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!bindLlama(env)) return nullptr;
    freeModel();
    g_stop = false;

    llama_model_params modelParams = p_llama_model_default_params();
    modelParams.n_gpu_layers = 0;
    modelParams.use_mlock = false;  // Android 的 RLIMIT_MEMLOCK 太小
    const char* modelPath = env->GetStringUTFChars(path, nullptr);
    g_model = p_llama_model_load_from_file(modelPath, modelParams);
    env->ReleaseStringUTFChars(path, modelPath);
    if (g_model == nullptr) {
        throwRuntime(env, "模型載入失敗");
        return nullptr;
    }

    llama_context_params contextParams = p_llama_context_default_params();
    contextParams.n_ctx = static_cast<uint32_t>(contextSize);
    // 整段 prompt 一次送進 llama_decode，內部仍以 n_ubatch（預設 512）分段計算
    contextParams.n_batch = static_cast<uint32_t>(contextSize);
    contextParams.n_threads = threads;
    contextParams.n_threads_batch = threads;
    // 頁面關閉時不必等整段 prompt 算完：CPU 後端在每個運算節點之間檢查
    contextParams.abort_callback = [](void*) { return g_stop.load(); };
    g_ctx = p_llama_init_from_model(g_model, contextParams);
    if (g_ctx == nullptr) {
        freeModel();
        throwRuntime(env, "無法建立 llama context");
        return nullptr;
    }
    g_vocab = p_llama_model_get_vocab(g_model);
    const char* systemInfo = p_llama_print_system_info();
    LOGI("模型已載入：ctx %u，%d threads，%s", p_llama_n_ctx(g_ctx), threads, systemInfo);
    return env->NewStringUTF(systemInfo);
}

jint nativeCountTokens(JNIEnv* env, jobject, jbyteArray text) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_ctx == nullptr) {
        throwRuntime(env, "模型尚未載入");
        return 0;
    }
    return static_cast<jint>(tokenize(toString(env, text)).size());
}

// 預熱：先把固定的 system prompt 算進 KV cache
jint nativePrefill(JNIEnv* env, jobject, jbyteArray prompt) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_ctx == nullptr) {
        throwRuntime(env, "模型尚未載入");
        return 0;
    }
    const int reused = prefill(tokenize(toString(env, prompt)));
    if (reused == kFailedCode) throwRuntime(env, "prompt 計算失敗");
    return reused;
}

// 回傳 [prompt token 數, 沿用的 token 數, prompt 計算 ms, 生成 token 數, 生成 ms, 停止原因]；
// 生成的文字以 onPiece 逐段回呼，每段都是完整的 UTF-8 字元
jlongArray nativeGenerate(JNIEnv* env, jobject bridge, jbyteArray promptBytes, jint maxTokens,
                          jfloat temperature, jfloat repeatPenalty, jint penaltyLastN, jint topK,
                          jfloat topP, jfloat minP, jobjectArray stopWordArray) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_ctx == nullptr) {
        throwRuntime(env, "模型尚未載入");
        return nullptr;
    }
    const auto started = std::chrono::steady_clock::now();
    const std::vector<llama_token> tokens = tokenize(toString(env, promptBytes));
    const auto contextSize = static_cast<size_t>(p_llama_n_ctx(g_ctx));
    if (tokens.empty()) {
        throwRuntime(env, "prompt 是空的");
        return nullptr;
    }
    if (tokens.size() + static_cast<size_t>(std::max(maxTokens, 0)) > contextSize) {
        throwRuntime(env, "prompt " + std::to_string(tokens.size()) + " tokens 加上回答上限 " +
                              std::to_string(maxTokens) + " 超過 context " + std::to_string(contextSize));
        return nullptr;
    }
    std::vector<std::string> stopWords;
    for (jsize i = 0; i < env->GetArrayLength(stopWordArray); i++) {
        auto word = static_cast<jbyteArray>(env->GetObjectArrayElement(stopWordArray, i));
        stopWords.push_back(toString(env, word));
        env->DeleteLocalRef(word);
    }

    jlong reason = kLimit;
    jlong generated = 0;
    const int reused = prefill(tokens);
    const auto prefilled = std::chrono::steady_clock::now();
    if (reused == kFailedCode) {
        throwRuntime(env, "prompt 計算失敗");
        return nullptr;
    }
    if (reused == kAbortedCode) {
        reason = kAborted;
    } else {
        llama_sampler* sampler = p_llama_sampler_chain_init(p_llama_sampler_chain_default_params());
        // 順序同 llama.cpp 的預設取樣鏈：重複懲罰 → top-k → top-p → min-p → 溫度 → 抽樣
        if (repeatPenalty != 1.0f && penaltyLastN != 0) {
            p_llama_sampler_chain_add(sampler, p_llama_sampler_init_penalties(penaltyLastN, repeatPenalty, 0.0f, 0.0f));
        }
        if (topK > 0) p_llama_sampler_chain_add(sampler, p_llama_sampler_init_top_k(topK));
        if (topP < 1.0f) p_llama_sampler_chain_add(sampler, p_llama_sampler_init_top_p(topP, 1));
        if (minP > 0.0f) p_llama_sampler_chain_add(sampler, p_llama_sampler_init_min_p(minP, 1));
        p_llama_sampler_chain_add(sampler, p_llama_sampler_init_temp(temperature));
        p_llama_sampler_chain_add(sampler, p_llama_sampler_init_dist(LLAMA_DEFAULT_SEED));
        // 與 fllama 相同，prompt 的最後幾個 token 也算進重複懲罰的範圍
        const size_t window = penaltyLastN < 0 ? tokens.size() : std::min(tokens.size(), static_cast<size_t>(penaltyLastN));
        for (size_t i = tokens.size() - window; i < tokens.size(); i++) p_llama_sampler_accept(sampler, tokens[i]);

        jclass bridgeClass = env->GetObjectClass(bridge);
        jmethodID onPiece = env->GetMethodID(bridgeClass, "onPiece", "([B)V");
        std::string pending;  // 還沒湊成完整字元的位元組
        std::string text;     // 已送出的文字，用來找停止詞
        while (generated < maxTokens) {
            if (g_stop) {
                reason = kAborted;
                break;
            }
            llama_token token = p_llama_sampler_sample(sampler, g_ctx, -1);
            if (p_llama_vocab_is_eog(g_vocab, token)) {
                reason = kEndOfText;
                break;
            }
            pending += tokenPiece(token);
            const size_t complete = completeUtf8Length(pending);
            std::string piece = pending.substr(0, complete);
            pending.erase(0, complete);
            // 停止詞（<|im_start|>、連續空行）：停止詞本身與之後的文字都不送出，這個 token 也不放進 KV cache
            bool stopped = false;
            if (!piece.empty()) {
                const std::string candidate = text + piece;
                size_t cut = std::string::npos;
                for (const std::string& word : stopWords) {
                    if (word.empty()) continue;
                    const size_t from = text.size() >= word.size() ? text.size() - word.size() + 1 : 0;
                    cut = std::min(cut, candidate.find(word, from));
                }
                if (cut != std::string::npos) {
                    piece = cut > text.size() ? candidate.substr(text.size(), cut - text.size()) : "";
                    stopped = true;
                }
            }
            if (!piece.empty()) {
                text += piece;
                jbyteArray bytes = toBytes(env, piece);
                env->CallVoidMethod(bridge, onPiece, bytes);
                env->DeleteLocalRef(bytes);
                if (env->ExceptionCheck()) env->ExceptionClear();
            }
            if (stopped) {
                reason = kStopWord;
                break;
            }
            generated++;
            if (p_llama_decode(g_ctx, p_llama_batch_get_one(&token, 1)) != 0) {
                p_llama_memory_clear(p_llama_get_memory(g_ctx), true);
                g_cache.clear();
                reason = kAborted;  // 中止，或 decode 失敗（context 已預先保留足夠空間，不應發生）
                break;
            }
            g_cache.push_back(token);
        }
        p_llama_sampler_free(sampler);
        env->DeleteLocalRef(bridgeClass);
    }
    const auto finished = std::chrono::steady_clock::now();

    const jlong stats[] = {
        static_cast<jlong>(tokens.size()),
        static_cast<jlong>(std::max(reused, 0)),
        millisecondsBetween(started, prefilled),
        generated,
        millisecondsBetween(prefilled, finished),
        reason,
    };
    jlongArray result = env->NewLongArray(6);
    env->SetLongArrayRegion(result, 0, 6, stats);
    return result;
}

void nativeStop(JNIEnv*, jobject) { g_stop = true; }

void nativeResetStop(JNIEnv*, jobject) { g_stop = false; }

void nativeFree(JNIEnv*, jobject) {
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_bound) freeModel();
}

}  // namespace

extern "C" JNIEXPORT jint JNI_OnLoad(JavaVM* vm, void*) {
    JNIEnv* env = nullptr;
    if (vm->GetEnv(reinterpret_cast<void**>(&env), JNI_VERSION_1_6) != JNI_OK) return JNI_ERR;
    jclass bridge = env->FindClass("tw/oneleaf/app/LlamaBridge");
    if (bridge == nullptr) return JNI_ERR;
    const JNINativeMethod methods[] = {
        {"nativeLoad", "(Ljava/lang/String;II)Ljava/lang/String;", reinterpret_cast<void*>(nativeLoad)},
        {"nativeCountTokens", "([B)I", reinterpret_cast<void*>(nativeCountTokens)},
        {"nativePrefill", "([B)I", reinterpret_cast<void*>(nativePrefill)},
        {"nativeGenerate", "([BIFFIIFF[[B)[J", reinterpret_cast<void*>(nativeGenerate)},
        {"nativeStop", "()V", reinterpret_cast<void*>(nativeStop)},
        {"nativeResetStop", "()V", reinterpret_cast<void*>(nativeResetStop)},
        {"nativeFree", "()V", reinterpret_cast<void*>(nativeFree)},
    };
    if (env->RegisterNatives(bridge, methods, sizeof(methods) / sizeof(methods[0])) != JNI_OK) return JNI_ERR;
    env->DeleteLocalRef(bridge);
    return JNI_VERSION_1_6;
}
