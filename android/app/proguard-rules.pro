# ML Kit text recognition: R8 cannot see these optional script classes at
# compile time (they ship inside the ML Kit SDK), so it fails release builds
# with "Missing class" errors. We only use the default (Latin) recognizer;
# the other scripts' options classes are never referenced by app code.
-dontwarn com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions**
-dontwarn com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions**
-dontwarn com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions**
-dontwarn com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions**
