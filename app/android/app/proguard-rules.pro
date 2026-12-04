# ML Kit builds its services (SharedPrefManager, the model loaders...) through a
# component registry it discovers by reflection. R8 strips those registrars in
# release builds, so InputImage.fromByteArray hit a null SharedPrefManager and
# every camera frame failed with "InputImageConverterError: NullPointerException":
# the scanner never read a barcode in the installed app.
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_** { *; }
-keep class com.google_mlkit_** { *; }
-keep class com.google.firebase.components.** { *; }
-keep class * implements com.google.firebase.components.ComponentRegistrar { *; }
