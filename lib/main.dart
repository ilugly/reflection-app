import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'home.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = await rootBundle.loadString('config/Product.xcconfig');
  final name = config.split('=').last.trim();
  runApp(FieldApp(name: name));
}

class FieldApp extends StatelessWidget {
  const FieldApp({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: name,
      theme: fieldTheme,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ru'),
      supportedLocales: const [Locale('ru')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: QuietFieldHome(name: name),
    );
  }
}
