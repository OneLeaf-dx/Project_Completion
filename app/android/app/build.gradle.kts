import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// llama.cpp 引擎（src/main/cpp/oneleaf_llama.cpp）的標頭檔：取自 llama_flutter_android 內附的原始碼（pub cache），
// 與它編出、打包進 APK 的 libllama.so 同一版
val llamaCppDir = rootProject.findProject(":llama_flutter_android")
    ?.projectDir?.resolve("src/main/cpp/llama.cpp")
    ?: error("找不到 llama_flutter_android 套件，請先執行 flutter pub get")

// 內含語言模型的 APK（每版另附一份不含模型的）：建置時以 `flutter build apk -P bundledModel=<GGUF 路徑>` 指定，
// 檔案放進 assets/models，App 第一次啟動時複製到文件目錄（lib/llm_models.dart 的 BundledModel）。
// 沒有指定就不打包任何模型，和 0.8～0.9.3 相同。兩種 APK 一起建置與檢查見 tools/release/build_apks.py
val bundledModel = providers.gradleProperty("bundledModel").orNull?.takeIf { it.isNotBlank() }?.let { file(it) }
if (bundledModel != null && !bundledModel.isFile) error("bundledModel 指定的模型檔不存在：$bundledModel")

// 正式簽章（0.10.0 起）：android/key.properties 寫金鑰檔位置與密碼，金鑰檔放在 repo 外，兩者都不進版控
// （android/.gitignore）。沒有這個檔的人（例如其他組員自己建置）退回 debug 金鑰，裝的時候要先解除安裝正式版；
// 發布用的 APK 由 tools/release/build_apks.py 檢查是正式憑證
val keyProperties = rootProject.file("key.properties").takeIf { it.isFile }?.let { file ->
    Properties().apply { file.inputStream().use { load(it) } }
}
if (keyProperties == null) logger.warn("⚠️ 找不到 android/key.properties，release 版改用 debug 金鑰簽章（不能發布）")

abstract class BundleModelTask : DefaultTask() {
    @get:InputFile
    @get:PathSensitive(PathSensitivity.NAME_ONLY)
    abstract val model: RegularFileProperty

    @get:OutputDirectory
    abstract val outputDir: DirectoryProperty

    @TaskAction
    fun copy() {
        val dir = outputDir.get().asFile.resolve("models")
        dir.deleteRecursively()
        dir.mkdirs()
        val source = model.get().asFile
        source.copyTo(dir.resolve(source.name))
    }
}

androidComponents {
    onVariants { variant ->
        if (bundledModel != null) {
            val task = tasks.register<BundleModelTask>(
                "bundle${variant.name.replaceFirstChar { it.uppercase() }}Model",
            ) { model.set(bundledModel) }
            variant.sources.assets?.addGeneratedSourceDirectory(task, BundleModelTask::outputDir)
        }
    }
}

android {
    namespace = "tw.oneleaf.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // 🎯 全部統一改為 11
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    defaultConfig {
        applicationId = "tw.oneleaf.app"
        // llama_flutter_android 需要 Android 8.0（API 26）以上
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        ndk {
            // 只打包 arm64：llama_flutter_android 只編 arm64，fllama 在其他架構也跑不了本地 LLM；
            // 測試機與目標手機都是 arm64，少打包兩份原生函式庫（約 17 MB）。
            // Flutter 外掛套用時已先填入 armeabi-v7a、arm64-v8a、x86_64，要先清掉，只加的話不會生效
            abiFilters.clear()
            abiFilters.add("arm64-v8a")
        }
        externalNativeBuild {
            cmake {
                arguments += "-DLLAMA_CPP_DIR=${llamaCppDir.absolutePath.replace('\\', '/')}"
            }
        }
    }

    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }

    androidResources {
        // 內含的 GGUF 不壓縮：Q8_0 幾乎壓不小，壓縮只會拖慢建置，而且不壓縮才取得到檔案長度（AssetManager.openFd）
        noCompress += "gguf"
    }

    signingConfigs {
        if (keyProperties != null) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (keyProperties != null) "release" else "debug")
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
                )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_11)
    }
}

flutter {
    source = "../.."
}