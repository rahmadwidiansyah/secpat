// Entry point untuk menjalankan alur integrasi yang sama di perangkat.
//
// Logika test berada di `test/integration/phase2_integration_test.dart` agar
// bisa dijalankan headless dengan `flutter test`. Wrapper ini memakai ulang
// main() tersebut saat dijalankan lewat `flutter test integration_test/...`
// pada device/emulator.
import '../test/integration/phase2_integration_test.dart' as headless;

void main() => headless.main();
