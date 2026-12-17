# google_mlkit_text_recognition compiles against the optional Chinese,
# Devanagari, Japanese and Korean recognizers but Brokercut only bundles the
# Latin model. Tell R8 the missing optional classes are expected.
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**
