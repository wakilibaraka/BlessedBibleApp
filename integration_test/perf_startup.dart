import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart' show find;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:the_blessed_bible/main.dart' as app;

// Launch directly so the host can time process creation without a test driver.
void main() {
  if (!kProfileMode) throw StateError('Run the startup probe in profile mode');
  final binding = WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({
    'onboarding_complete': true,
    'default_start_tab': 1,
    'show_reading_tips': false,
    'app_locale': 'en',
  });
  final genesis =
      find.textContaining('In the beginning', findRichText: true).hitTestable();
  void check(Duration _) {
    if (genesis.evaluate().isNotEmpty) {
      debugPrintSynchronously(
          'PERF_READABLE_US ${DateTime.now().microsecondsSinceEpoch}');
      return;
    }
    binding.addPostFrameCallback(check);
  }

  binding.addPostFrameCallback(check);
  app.main();
}
