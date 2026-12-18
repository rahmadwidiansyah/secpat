# SQLCipher is reached from native JNI code, so R8 cannot see these Java
# references. Keep both legacy and current class packages used by the native
# libraries packaged by sqflite_sqlcipher and sqlcipher_flutter_libs.
-keep class net.sqlcipher.** { *; }
-keep class net.zetetic.** { *; }
-dontwarn net.sqlcipher.**
-dontwarn net.zetetic.**
