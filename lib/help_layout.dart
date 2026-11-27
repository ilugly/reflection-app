import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({
    super.key,
    required this.title,
    required this.children,
    this.pageKey,
    this.footer,
  });
  final String title;
  final Key? pageKey;
  final Widget? footer;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  key: pageKey,
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
                  children: children,
                ),
              ),
              if (footer case final action?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
                  child: action,
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class HelpHeading extends StatelessWidget {
  const HelpHeading(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 28,
          height: 1.12,
          letterSpacing: -.6,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

class HelpLink extends StatelessWidget {
  const HelpLink(this.title, this.detail, this.onTap, {super.key});
  final String title;
  final String detail;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 5),
        title: Text(title),
        subtitle: Text(
          detail,
          style: const TextStyle(color: FieldColors.muted),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
      const Divider(height: 1, color: FieldColors.line),
    ],
  );
}

void openHelpPage(BuildContext context, Widget page) {
  Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
}
