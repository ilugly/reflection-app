import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'copy.dart';
import 'draft.dart';
import 'draft_store.dart';
import 'entry_page.dart';
import 'screening_pages.dart';
import 'practice_library.dart';
import 'history.dart';
import 'point_field.dart';
import 'theme.dart';

class QuietFieldHome extends StatefulWidget {
  const QuietFieldHome({super.key, required this.name, required this.store});

  final String name;
  final DraftStore store;

  @override
  State<QuietFieldHome> createState() => _QuietFieldHomeState();
}

class _QuietFieldHomeState extends State<QuietFieldHome> {
  Draft? _draft;
  bool _loading = true;
  bool _readFailed = false;
  bool _editorOpen = false;

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  Future<void> _read() async {
    setState(() {
      _loading = true;
      _readFailed = false;
    });
    try {
      final draft = await widget.store.read();
      if (mounted) setState(() => _draft = draft);
    } catch (_) {
      if (mounted) setState(() => _readFailed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(Widget page) async {
    if (_editorOpen) return;
    _editorOpen = true;
    await Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => page));
    if (!mounted) return;
    _editorOpen = false;
    await _read();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: FieldColors.background,
      ),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: LayoutBuilder(builder: _buildContent),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, BoxConstraints bounds) {
    final inset = (bounds.maxWidth * .064).clamp(20.0, 36.0);
    final fieldHeight = math.min(
      bounds.maxWidth * .52,
      (bounds.maxHeight - 550).clamp(32.0, 220.0),
    );
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 22, inset, 16),
          sliver: SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HomeHeader(name: widget.name),
                const SizedBox(height: 12),
                ExcludeSemantics(
                  child: RepaintBoundary(
                    child: SizedBox(
                      height: fieldHeight,
                      child: const CustomPaint(painter: PointField()),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text(
                    HomeCopy.question,
                    style: TextStyle(
                      fontSize: (bounds.maxWidth * .095).clamp(34.0, 48.0),
                      fontWeight: FontWeight.w500,
                      letterSpacing: -1.8,
                      height: 1.04,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  HomeCopy.invitation,
                  style: TextStyle(
                    fontSize: 17,
                    color: FieldColors.muted,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 18),
                const Spacer(),
                _HomeAction(
                  primary: true,
                  label: 'Проверить самочувствие',
                  onTap: () => _open(ScreeningList(store: widget.store)),
                ),
                const SizedBox(height: 4),
                _HomeAction(
                  primary: false,
                  label: 'Практики КПТ',
                  onTap: () => _open(PracticeLibrary(store: widget.store)),
                ),
                const Divider(height: 1, thickness: 1, color: FieldColors.line),
                if (_readFailed) ...[
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(HomeCopy.readError),
                  ),
                  _HomeAction(
                    primary: true,
                    label: EditorCopy.retry,
                    onTap: _read,
                  ),
                ] else
                  _HomeAction(
                    primary: false,
                    label: _draft?.activityId != null
                        ? 'Продолжить практику'
                        : (_draft == null ? HomeCopy.write : HomeCopy.resume),
                    onTap: _loading
                        ? null
                        : () => _open(
                            entryPage(widget.store, _draft, EditorCopy.back),
                          ),
                  ),
                const Divider(height: 1, thickness: 1, color: FieldColors.line),
                _HomeAction(
                  primary: false,
                  label: HomeCopy.entries,
                  onTap: _loading
                      ? null
                      : () => _open(EntryHistory(store: widget.store)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 4,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: FieldColors.accent,
              ),
              child: SizedBox.square(dimension: 8),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Text(
          DateFormat.MMMMd('ru').format(DateTime.now()),
          style: const TextStyle(fontSize: 14, color: FieldColors.muted),
        ),
      ],
    );
  }
}

class _HomeAction extends StatelessWidget {
  const _HomeAction({required this.primary, required this.label, this.onTap});

  final bool primary;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = primary ? FieldColors.background : FieldColors.muted;
    return Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        color: primary ? FieldColors.button : Colors.transparent,
        borderRadius: BorderRadius.circular(50),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(50),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: primary ? 52 : 50),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: primary ? 18 : 0,
                vertical: 10,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: primary ? 17 : 16,
                        fontWeight: FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    primary ? Icons.north_east : Icons.east,
                    size: primary ? 25 : 20,
                    color: color,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
