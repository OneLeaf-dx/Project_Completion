package tw.oneleaf.app

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

// App 0.8 的 llama.cpp 引擎（lib/llm_engine.dart 的 LlamaCppBackend），原生程式在 src/main/cpp/oneleaf_llama.cpp。
// 載入、斷詞、生成在同一條背景執行緒依序執行；生成的文字片段經 EventChannel 即時送到 Dart，
// 完整文字與統計在 generate 的回傳值裡
class LlamaBridge(messenger: BinaryMessenger) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {
    private val methods = MethodChannel(messenger, "oneleaf/llm")
    private val tokens = EventChannel(messenger, "oneleaf/llm/tokens")
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private val generated = StringBuilder() // 只在 worker 執行緒存取

    // 停止請求以生成編號比對：頁面關閉時生成可能還在排隊，或剛好已經結束；
    // 不比對的話，晚到的停止請求會讓下一次生成一開始就中止
    private val stopLock = Any()
    private var activeId = -1L
    private var stoppedId = -1L

    init {
        methods.setMethodCallHandler(this)
        tokens.setStreamHandler(this)
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
    }

    override fun onCancel(arguments: Any?) {
        sink = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (!available) {
            result.error("unavailable", "無法載入 llama.cpp 函式庫：$loadError", null)
            return
        }
        when (call.method) {
            "load" -> background(result) {
                clearStopRequests() // 停止請求只對目前的模型有意義
                nativeLoad(
                    call.argument<String>("path")!!,
                    call.argument<Int>("contextSize")!!,
                    call.argument<Int>("threads")!!,
                )
            }
            "countTokens" -> background(result) {
                nativeCountTokens(call.argument<String>("text")!!.toByteArray())
            }
            "prefill" -> background(result) {
                nativePrefill(call.argument<String>("prompt")!!.toByteArray())
            }
            "generate" -> background(result) { generate(call) }
            "stop" -> {
                stop(call.argument<Number>("id")!!.toLong())
                result.success(null)
            }
            "free" -> background(result) {
                nativeFree()
                clearStopRequests()
                null
            }
            else -> result.notImplemented()
        }
    }

    private fun generate(call: MethodCall): Map<String, Any> {
        val id = call.argument<Number>("id")!!.toLong()
        val start = synchronized(stopLock) {
            (stoppedId != id).also {
                if (it) {
                    activeId = id
                    nativeResetStop()
                }
            }
        }
        if (!start) return mapOf("text" to "", "generatedTokens" to 0L, "stopReason" to STOP_ABORTED)
        generated.setLength(0)
        try {
            val stats = nativeGenerate(
                call.argument<String>("prompt")!!.toByteArray(),
                call.argument<Int>("maxTokens")!!,
                call.argument<Double>("temperature")!!.toFloat(),
                call.argument<Double>("repeatPenalty")!!.toFloat(),
                call.argument<Int>("penaltyLastN")!!,
                call.argument<Int>("topK")!!,
                call.argument<Double>("topP")!!.toFloat(),
                call.argument<Double>("minP")!!.toFloat(),
                call.argument<List<String>>("stop")!!.map { it.toByteArray() }.toTypedArray(),
            )
            return mapOf(
                "text" to generated.toString(),
                "promptTokens" to stats[0],
                "reusedTokens" to stats[1],
                "promptMs" to stats[2],
                "generatedTokens" to stats[3],
                "generateMs" to stats[4],
                "stopReason" to stats[5],
            )
        } finally {
            synchronized(stopLock) { activeId = -1L }
        }
    }

    private fun clearStopRequests() = synchronized(stopLock) { stoppedId = -1L }

    private fun stop(id: Long) = synchronized(stopLock) {
        stoppedId = id
        if (activeId == id) nativeStop()
    }

    // 原生端在 worker 執行緒呼叫，每段都是完整的 UTF-8 字元
    @Suppress("unused")
    fun onPiece(bytes: ByteArray) {
        val piece = String(bytes, Charsets.UTF_8)
        generated.append(piece)
        main.post { sink?.success(piece) }
    }

    fun dispose() {
        if (!available) return
        nativeStop()
        worker.execute { nativeFree() }
        worker.shutdown()
    }

    private fun background(result: MethodChannel.Result, block: () -> Any?) {
        worker.execute {
            try {
                val value = block()
                main.post { result.success(value) }
            } catch (e: Throwable) {
                main.post { result.error("llama", e.message ?: e.toString(), null) }
            }
        }
    }

    companion object {
        const val STOP_ABORTED = 3L
        private var loadError: String? = null

        // libllama.so 由 llama_flutter_android 打包（只有 arm64）；先載入它，oneleaf_llama 才 dlopen 得到同一份
        val available: Boolean = try {
            System.loadLibrary("llama")
            System.loadLibrary("oneleaf_llama")
            true
        } catch (e: Throwable) {
            loadError = e.message
            false
        }
    }

    // 以 JNI_OnLoad 的 RegisterNatives 綁定（proguard-rules.pro 要保留這個類別的名稱與方法）
    private external fun nativeLoad(path: String, contextSize: Int, threads: Int): String
    private external fun nativeCountTokens(text: ByteArray): Int
    private external fun nativePrefill(prompt: ByteArray): Int
    private external fun nativeGenerate(
        prompt: ByteArray,
        maxTokens: Int,
        temperature: Float,
        repeatPenalty: Float,
        penaltyLastN: Int,
        topK: Int,
        topP: Float,
        minP: Float,
        stopWords: Array<ByteArray>,
    ): LongArray
    private external fun nativeStop()
    private external fun nativeResetStop()
    private external fun nativeFree()
}
