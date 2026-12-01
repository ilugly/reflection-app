import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'draft_store.dart';
import 'emotion_store.dart';
import 'home.dart';
import 'practice_plan_store.dart';
import 'self_care_store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = await rootBundle.loadString('config/Product.xcconfig');
  final name = config.split('=').last.trim();
  runApp(FieldApp(name: name));
}

class FieldApp extends StatelessWidget {
  const FieldApp({
    super.key,
    required this.name,
    this.store = const SecureDraftStore(),
    this.planStore = const SecurePracticePlanStore(),
    this.emotionStore = const SecureEmotionStore(),
    this.careStore = const SecureCareStore(),
  });

  final String name;
  final DraftStore store;
  final PracticePlanStore planStore;
  final EmotionStore emotionStore;
  final CareStore careStore;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: name,
      theme: fieldTheme,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: QuietFieldHome(
        name: name,
        store: store,
        planStore: planStore,
        emotionStore: emotionStore,
        careStore: careStore,
      ),
    );
  }
}
