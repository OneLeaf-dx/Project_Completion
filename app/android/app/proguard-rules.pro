# 忽略 Flutter Play Store 相關缺少的 Class 警告
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }

# 防止 R8 混淆 fllama 與 native C++ 相關的介面
-keep class ink.xcl.fllama.** { *; }
-dontwarn ink.xcl.fllama.**

# llama_flutter_android：C++ 透過 JNI 呼叫 Kotlin 的回呼（onToken 等），套件沒有自帶保留規則，
# 被 R8 改名時打包不會報錯、執行時才當掉。以下沿用 citrus-rag-mobile 在實機驗證過的規則
-keep class kotlin.jvm.functions.** { *; }
-keep interface kotlin.jvm.functions.** { *; }
-keep class kotlin.reflect.** { *; }
-keep class com.write4me.llama_flutter_android.** { *; }
-keep class * implements com.write4me.llama_flutter_android.** { *; }

# App 自己的 llama.cpp 橋接（LlamaBridge.kt）：原生端在 JNI_OnLoad 以類別名稱找它、以方法名稱註冊 native 方法，
# 生成時再以名稱回呼 onPiece，名稱被 R8 改掉就會在執行時失敗
-keep class tw.oneleaf.app.LlamaBridge { *; }
