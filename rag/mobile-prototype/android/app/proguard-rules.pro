# Keep Kotlin reflection and function types for JNI callbacks
-keep class kotlin.jvm.functions.** { *; }
-keep interface kotlin.jvm.functions.** { *; }
-keep class kotlin.reflect.** { *; }

# Keep Llama Flutter Android plugin and all its native JNI mappings
-keep class com.write4me.llama_flutter_android.** { *; }
-keep class * implements com.write4me.llama_flutter_android.** { *; }
