# Optional Play Core deferred components are not used by Mallow (no Play
# Store, no dynamic features), so R8 may ignore those references.
-dontwarn com.google.android.play.core.**

# Mallow has no reflection-based plugins. These rules only cover the
# annotations Flutter plugins are allowed to use.
-keepattributes *Annotation*
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
