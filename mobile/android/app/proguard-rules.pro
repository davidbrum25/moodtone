# Flutter wrapper and engine embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Moodtone native bridge, activity, and widget receivers
-keep class ar.brusan.moodtone.** { *; }

# CameraX & Flutter camera_android_camerax plugin safety rules
-keep class androidx.camera.** { *; }
-dontwarn androidx.camera.**
-keep class io.flutter.plugins.camerax.** { *; }

# Keep Parcelable / AppWidget metadata annotations intact
-keepattributes *Annotation*,EnclosingMethod,Signature,InnerClasses
-keepclassmembers class * implements android.os.Parcelable {
    public static final ** CREATOR;
}

# Preserve JNI methods (used by dart_lang/jni & flutter embedding)
-keepclasseswithmembernames class * {
    native <methods>;
}
-keep class com.github.dart_lang.jni.** { *; }

# Optional Play Core deferred-components classes referenced by Flutter embedding
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**

