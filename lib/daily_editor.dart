import 'package:material_ui/material_ui.dart';

import 'help_layout.dart';
import 'history_copy.dart';

Future<bool> confirmRecordDeletion(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text(HistoryCopy.confirmTitle),
        content: Text(title, maxLines: 4, overflow: TextOverflow.ellipsis),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(HistoryCopy.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(HistoryCopy.delete),
          ),
        ],
      ),
    ) ??
    false;

class DailyEditor extends StatefulWidget {
  const DailyEditor({
    super.key,
    required this.title,
    required this.children,
    this.save,
    this.delete,
    this.deleteTitle,
  });

  final String title;
  final List<Widget> children;
  final Future<void> Function()? save;
  final Future<void> Function()? delete;
  final String? deleteTitle;

  @override
  State<DailyEditor> createState() => _DailyEditorState();
}

class _DailyEditorState extends State<DailyEditor> {
  bool _busy = false;
  String? _error;

  Future<void> _submit(
    Future<void> Function() action, {
    bool deleting = false,
  }) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (deleting &&
          !await confirmRecordDeletion(context, widget.deleteTitle!)) {
        return;
      }
      await action();
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = deleting
              ? HistoryCopy.deleteError
              : 'Не удалось сохранить запись. Попробуйте ещё раз.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: HelpPage(
      title: widget.title,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error case final error?)
            Semantics(liveRegion: true, child: Text(error)),
          FilledButton(
            onPressed: _busy || widget.save == null
                ? null
                : () => _submit(widget.save!),
            child: Text(_busy ? 'Сохраняем…' : 'Сохранить'),
          ),
        ],
      ),
      children: [
        AbsorbPointer(
          absorbing: _busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: widget.children,
          ),
        ),
        if (widget.delete case final delete?)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _busy ? null : () => _submit(delete, deleting: true),
              child: const Text(HistoryCopy.delete),
            ),
          ),
      ],
    ),
  );
}
