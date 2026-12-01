import 'package:material_ui/material_ui.dart';

import 'help_layout.dart';
import 'home_preferences.dart';

class PersonalizationPage extends StatefulWidget {
  const PersonalizationPage({
    super.key,
    required this.initial,
    required this.onSave,
  });

  final HomePreferences initial;
  final Future<void> Function(HomePreferences) onSave;

  @override
  State<PersonalizationPage> createState() => _PersonalizationPageState();
}

class _PersonalizationPageState extends State<PersonalizationPage> {
  late HomePreferences _value = widget.initial;
  bool _busy = false;
  bool _failed = false;

  void _edit(HomePreferences next) => setState(() {
    _value = next;
    _failed = false;
  });

  void _move(int index, int delta) {
    final order = [..._value.order];
    final target = index + delta;
    if (target < 0 || target >= order.length) return;
    final module = order.removeAt(index);
    order.insert(target, module);
    _edit(_value.copyWith(order: order));
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.onSave(_value);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: HelpPage(
      title: 'Персонализация',
      children: [
        const HelpHeading('Что вам интересно?'),
        const Text('Выберите любые направления, затем нажмите «Подобрать блоки по интересам» или настройте их вручную. Все инструменты остаются доступными.'),
        const SizedBox(height: 8),
        for (final interest in HomeInterest.values)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(interest.label),
            value: _value.interests.contains(interest),
            onChanged: _busy ? null : (enabled) {
              final interests = {..._value.interests};
              if (enabled == true) {
                interests.add(interest);
              } else {
                interests.remove(interest);
              }
              _edit(_value.copyWith(interests: interests));
            },
          ),
        OutlinedButton(
          onPressed: _busy ? null : () => _edit(_value.suggest(_value.interests)),
          child: const Text('Подобрать блоки по интересам'),
        ),
        const SizedBox(height: 24),
        const HelpHeading('Главный экран'),
        const Text('Скрывайте ненужные блоки и меняйте их порядок. Записи при этом не удаляются.'),
        const SizedBox(height: 12),
        for (final (index, module) in _value.order.indexed)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(module.label),
                value: !_value.hidden.contains(module),
                onChanged: _busy ? null : (enabled) {
                  final hidden = {..._value.hidden};
                  if (enabled) {
                    hidden.remove(module);
                  } else {
                    hidden.add(module);
                  }
                  _edit(_value.copyWith(hidden: hidden));
                },
              ),
              Wrap(
                children: [
                  TextButton(
                    onPressed: _busy || index == 0 ? null : () => _move(index, -1),
                    child: Text('Выше: ${module.label}'),
                  ),
                  TextButton(
                    onPressed: _busy || index == _value.order.length - 1
                        ? null : () => _move(index, 1),
                    child: Text('Ниже: ${module.label}'),
                  ),
                ],
              ),
              const Divider(),
            ],
          ),
        TextButton(
          onPressed: _busy ? null : () => _edit(_value.copyWith(
            order: HomeModule.values,
            hidden: const [HomeModule.catalog],
          )),
          child: const Text('Вернуть стандартный порядок и блоки'),
        ),
      ],
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_failed)
            const Semantics(
              liveRegion: true,
              child: Text('Не удалось сохранить настройки. Попробуйте ещё раз.'),
            ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Сохраняем…' : 'Сохранить настройки'),
          ),
        ],
      ),
    ),
  );
}
