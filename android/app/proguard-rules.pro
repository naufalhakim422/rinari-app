# Preserve Flutter Wrapper, SQLite3 / Drift JNI, and Local Notification Receiver classes under R8
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.example.rinari_app.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-dontwarn java.lang.invoke.StringConcatFactory
