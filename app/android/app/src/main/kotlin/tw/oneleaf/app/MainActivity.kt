package tw.oneleaf.app

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private var llama: LlamaBridge? = null
    private lateinit var models: MethodChannel
    private var pendingImport: MethodChannel.Result? = null
    private var importDestDir: String? = null

    // 開發者模式用：手機資訊與 App 版本（lib/dev_mode.dart 的 DeviceInfo）、
    // 匯出結果的公用 Download 目錄（lib/export.dart）
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "oneleaf/device")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "info" -> result.success(deviceInfo())
                    "downloadsDir" -> result.success(downloadsDir())
                    else -> result.notImplemented()
                }
            }
        // 語言模型檔的匯入（lib/llm_models.dart 的 ModelImporter）與內含模型的複製（BundledModel）
        models = MethodChannel(messenger, "oneleaf/models")
        models.setMethodCallHandler { call, result ->
            when (call.method) {
                "importModel" -> pickModel(call.argument<String>("destDir")!!, result)
                "bundledModel" -> result.success(bundledModel())
                "extractBundledModel" -> extractBundledModel(call.argument<String>("destDir")!!, result)
                else -> result.notImplemented()
            }
        }
        llama = LlamaBridge(messenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        llama?.dispose()
        llama = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // 以系統的檔案選擇器（Storage Access Framework）挑 GGUF：由使用者挑選不需要任何儲存權限，
    // Android 11 起 App 也不能直接讀別的 App 放在 Download 的非媒體檔
    private fun pickModel(destDir: String, result: MethodChannel.Result) {
        if (pendingImport != null) {
            result.error("busy", "正在匯入其他模型", null)
            return
        }
        pendingImport = result
        importDestDir = destDir
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*" // GGUF 沒有固定的 MIME 類型
        }
        @Suppress("DEPRECATION")
        startActivityForResult(intent, REQUEST_IMPORT_MODEL)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_IMPORT_MODEL) return
        val result = pendingImport ?: return
        val destDir = importDestDir!!
        pendingImport = null
        importDestDir = null
        val uri = data?.data
        if (resultCode != RESULT_OK || uri == null) {
            result.success(null) // 使用者取消
            return
        }
        Thread {
            var name = uri.lastPathSegment ?: "model.gguf"
            var size = -1L
            try {
                contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)
                    ?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            name = cursor.getString(0) ?: name
                            if (!cursor.isNull(1)) size = cursor.getLong(1)
                        }
                    }
            } catch (_: Exception) {
                // 查不到檔名與大小不影響複製，只是沒有進度
            }
            copyModel(name, size, destDir, "import.gguf.tmp", "importProgress", result) {
                contentResolver.openInputStream(uri) ?: throw IOException("無法開啟 $name")
            }
        }.start()
    }

    // 內含語言模型的 APK（android/app/build.gradle.kts 的 bundledModel）把 GGUF 放在 assets/models，
    // 不含模型的 APK 沒有這個資料夾
    private fun bundledModelName(): String? =
        assets.list(BUNDLED_MODEL_DIR)?.firstOrNull { it.endsWith(".gguf") }

    private fun bundledModel(): Map<String, Any>? {
        val name = bundledModelName() ?: return null
        // 建置時設成不壓縮（noCompress），才取得到長度
        val bytes = assets.openFd("$BUNDLED_MODEL_DIR/$name").use { it.length }
        return mapOf("name" to name, "bytes" to bytes)
    }

    // llama.cpp 以檔案路徑 mmap 模型，讀不到 APK 裡的檔案，第一次啟動要複製到文件目錄
    private fun extractBundledModel(destDir: String, result: MethodChannel.Result) {
        val info = bundledModel()
        if (info == null) {
            result.error("import", "這個 APK 沒有內含語言模型", null)
            return
        }
        val name = info["name"] as String
        Thread {
            copyModel(name, info["bytes"] as Long, destDir, "bundled.gguf.tmp", "extractProgress", result) {
                assets.open("$BUNDLED_MODEL_DIR/$name")
            }
        }.start()
    }

    // 複製到暫存檔並同時計算 SHA-256（400 MB 只讀一次）；辨識是哪個模型、改名由 Dart 端決定
    private fun copyModel(
        name: String,
        size: Long,
        destDir: String,
        tmpName: String,
        progressMethod: String,
        result: MethodChannel.Result,
        open: () -> InputStream,
    ) {
        try {
            val dir = File(destDir)
            // 上次複製到一半被關掉留下的暫存檔先刪，空間才不會被多算（0.9.5）
            File(dir, tmpName).delete()
            if (size > 0 && dir.usableSpace < size + SPACE_MARGIN) {
                throw IOException("儲存空間不足：需要 ${size / MB} MB，剩下 ${dir.usableSpace / MB} MB")
            }
            val dest = File(dir, tmpName)
            val digest = MessageDigest.getInstance("SHA-256")
            var copied = 0L
            var reported = -1
            open().use { input ->
                FileOutputStream(dest).use { output ->
                    val buffer = ByteArray(1 shl 20)
                    while (true) {
                        val n = input.read(buffer)
                        if (n < 0) break
                        output.write(buffer, 0, n)
                        digest.update(buffer, 0, n)
                        copied += n
                        if (size > 0) {
                            val percent = (copied * 100 / size).toInt()
                            if (percent != reported) {
                                reported = percent
                                val progress = copied.toDouble() / size
                                runOnUiThread { models.invokeMethod(progressMethod, progress) }
                            }
                        }
                    }
                    output.fd.sync()
                }
            }
            val sha256 = digest.digest().joinToString("") { "%02x".format(it) }
            runOnUiThread {
                result.success(
                    mapOf("path" to dest.absolutePath, "sha256" to sha256, "name" to name, "bytes" to copied),
                )
            }
        } catch (e: Exception) {
            File(destDir, tmpName).delete()
            runOnUiThread { result.error("import", e.message ?: e.toString(), null) }
        }
    }

    // path_provider 的 getDownloadsDirectory 在 Android 回傳的是 App 專屬目錄，公用 Download 要自己取
    @Suppress("DEPRECATION")
    private fun downloadsDir(): String =
        Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS).absolutePath

    @Suppress("DEPRECATION")
    private fun deviceInfo(): Map<String, Any?> {
        val memory = ActivityManager.MemoryInfo()
        (getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager).getMemoryInfo(memory)
        val pkg = packageManager.getPackageInfo(packageName, 0)
        return mapOf(
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            // Build.SOC_MODEL 從 Android 12 才有，例如 Snapdragon 662 回報 SM6115
            "soc" to if (Build.VERSION.SDK_INT >= 31) "${Build.SOC_MANUFACTURER} ${Build.SOC_MODEL}" else Build.HARDWARE,
            "release" to Build.VERSION.RELEASE,
            "sdk" to Build.VERSION.SDK_INT,
            "totalMemBytes" to memory.totalMem,
            "versionName" to pkg.versionName,
            "versionCode" to if (Build.VERSION.SDK_INT >= 28) pkg.longVersionCode else pkg.versionCode.toLong(),
        )
    }

    private companion object {
        const val REQUEST_IMPORT_MODEL = 4201
        const val BUNDLED_MODEL_DIR = "models"
        const val MB = 1024L * 1024L
        const val SPACE_MARGIN = 64 * MB
    }
}
