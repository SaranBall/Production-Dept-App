# ML Kit Text Recognition Keep Rules
-keep class com.google.mlkit.vision.text.** { *; }
-dontwarn com.google.mlkit.vision.text.**

# Prevent R8 from stripping ML Kit options
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }