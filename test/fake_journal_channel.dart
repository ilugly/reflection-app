import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeJournalChannel {
  FakeJournalChannel(String name) {
    final channel = MethodChannel('dev.local.reflection_app/$name');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, _handle);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  String? bytes;
  bool failRead = false;
  bool failBeforeWrite = false;
  bool failAfterWrite = false;
  int writes = 0;

  Future<Object?> _handle(MethodCall call) async {
    switch (call.method) {
      case 'read':
        if (failRead) throw PlatformException(code: 'local_storage_io');
        return bytes;
      case 'write':
        if (failBeforeWrite) throw PlatformException(code: 'local_storage_io');
        writes++;
        bytes = call.arguments as String;
        if (failAfterWrite) throw PlatformException(code: 'local_storage_io');
        return null;
      default:
        throw MissingPluginException();
    }
  }
}

void fakeDailyJournals() {
  FakeJournalChannel('emotions');
  FakeJournalChannel('self_care');
}
