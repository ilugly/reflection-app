import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'fake_journal_channel.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    // Tests outside the first-launch flow start on a returning user's home.
    FakeJournalChannel('preferences').bytes = jsonEncode({
      'schemaVersion': 1,
      'onboardingCompleted': true,
      'favorites': <String>[],
    });
  });
  await testMain();
}
