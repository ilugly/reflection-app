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
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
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
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(text, style: FieldType.heading),
    ),
  );
}

class HelpLink extends StatelessWidget {
  const HelpLink(
    this.title,
    this.detail,
    this.onTap, {
    super.key,
    this.inset = 0,
    this.showDivider = true,
    this.accented = false,
  });
  final String title;
  final String? detail;
  final VoidCallback onTap;
  final double inset;
  final bool showDivider;
  final bool accented;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        contentPadding: EdgeInsets.symmetric(horizontal: inset, vertical: 8),
        title: Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500),
        ),
        subtitle: detail == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  detail!,
                  style: const TextStyle(color: FieldColors.muted, height: 1.3),
                ),
              ),
        trailing: Icon(
          Icons.arrow_forward_rounded,
          color: accented ? FieldColors.accent : FieldColors.muted,
          size: 20,
        ),
        onTap: onTap,
      ),
      if (showDivider)
        Divider(
          height: 1,
          indent: inset,
          endIndent: inset,
          color: accented ? FieldColors.accentLine : FieldColors.line,
        ),
    ],
  );
}

void openHelpPage(BuildContext context, Widget page) {
  Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page));
}
