# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# freeRASP (Talsec) rules to prevent obfuscation stripping out their native checks
-keep class com.aheaditec.talsec.security.** { *; }
-keep interface com.aheaditec.talsec.security.** { *; }
-keep enum com.aheaditec.talsec.security.** { *; }
-keepclassmembers class * implements com.aheaditec.talsec.security.intf.PreComp { *; }

# Firebase Rules
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }

# Local Auth
-keep class io.flutter.plugins.localauth.** { *; }

# Ignore missing Play Core classes referenced by Flutter deferred components
-dontwarn com.google.android.play.core.splitcompat.**
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
