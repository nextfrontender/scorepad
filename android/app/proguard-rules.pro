# Flutter Wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-keep class io.flutter.embedding.engine.** { *; }
-keep class io.flutter.plugin.common.** { *; }

# Hive / Local DB
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
-keep class io.hive.** { *; }
-dontwarn io.hive.**

# App classes
-keep class com.example.fearless_falcons.** { *; }
