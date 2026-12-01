import 'package:material_ui/material_ui.dart';

import 'help_layout.dart';

const _urgentSupport =
    'Если вы в непосредственной опасности или боитесь, что можете навредить себе, обратитесь в местную экстренную службу или ближайшее приёмное отделение. Если возможно, попросите человека рядом побыть с вами и помочь обратиться за помощью.';

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) => const HelpPage(
    title: 'Нужна помощь',
    children: [
      HelpHeading('Если ситуация небезопасна'),
      Text(
        'Если вам угрожают или вас принуждают, прервите упражнение. Если это безопасно, свяжитесь с человеком, которому доверяете.',
      ),
      SizedBox(height: 16),
      Text(_urgentSupport),
      SizedBox(height: 16),
      HelpHeading('Если тревога мешает в повседневной жизни'),
      Text(
        'Если тревога долго мешает спать, работать или общаться, можно обсудить это с врачом или психологом. На встрече можно рассказать, в каких ситуациях вам особенно трудно.',
      ),
    ],
  );
}

class SupportLink extends StatelessWidget {
  const SupportLink({super.key});

  @override
  Widget build(BuildContext context) => HelpLink(
    'Если помощь нужна сейчас',
    null,
    () => openHelpPage(context, const SupportPage()),
    showDivider: false,
  );
}
