import 'package:material_ui/material_ui.dart';

import 'copy.dart';
import 'history_copy.dart';
import 'theme.dart';

class HistoryLoadError extends StatelessWidget {
  const HistoryLoadError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: SizedBox(
        width: 360,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _ErrorArtwork(),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              liveRegion: true,
              child: const Text(
                HistoryCopy.loadError,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, height: 1.2),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onRetry,
              child: const Text(EditorCopy.retry, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ErrorArtwork extends StatefulWidget {
  const _ErrorArtwork();

  @override
  State<_ErrorArtwork> createState() => _ErrorArtworkState();
}

class _ErrorArtworkState extends State<_ErrorArtwork>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool? _reduceMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion == _reduceMotion) return;
    if (reduceMotion) {
      _animation.value = 1;
    } else if (_reduceMotion == null) {
      _animation.forward();
    }
    _reduceMotion = reduceMotion;
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: FieldColors.line),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 2.45,
          child: RepaintBoundary(
            child: CustomPaint(painter: _GlitchPainter(_animation)),
          ),
        ),
      ),
    ),
  );
}

class _GlitchPainter extends CustomPainter {
  _GlitchPainter(this.animation) : super(repaint: animation);

  final Animation<double> animation;

  // Each pair offsets two narrow strips of the same word in opposite directions.
  static const _shifts = [
    (0.0, 0.0),
    (-.041, .063),
    (.018, -.047),
    (0.0, 0.0),
    (.047, -.025),
    (-.024, .012),
    (0.0, 0.0),
    (-.015, .023),
    (0.0, 0.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = const Color(0xff000000);
    canvas.drawRect(Offset.zero & size, background);

    final lettering = TextPainter(
      text: const TextSpan(
        text: 'ERROR',
        style: TextStyle(
          color: Color(0xffffffff),
          fontSize: 100,
          fontWeight: FontWeight.w900,
          letterSpacing: 4,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final scale = size.width * .81 / lettering.width;
    final x = (size.width - lettering.width * scale) / 2;
    final y = (size.height - lettering.height * scale) / 2;

    void drawWord(double shift) {
      canvas.save();
      canvas.translate(x + shift, y);
      canvas.scale(scale);
      lettering.paint(canvas, Offset.zero);
      canvas.restore();
    }

    drawWord(0);
    final frame = (animation.value * (_shifts.length - 1)).floor();
    final (upper, lower) = _shifts[frame];
    for (final (position, height, shift) in [
      (.42, .052, upper),
      (.57, .072, lower),
    ]) {
      if (shift == 0) continue;
      final strip = Rect.fromLTWH(
        0,
        size.height * position,
        size.width,
        size.height * height,
      );
      canvas.save();
      canvas.clipRect(strip, doAntiAlias: false);
      canvas.drawRect(strip, background);
      drawWord(size.width * shift);
      canvas.restore();
    }

    final scanLine = Paint()..color = const Color(0x5c000000);
    for (var y = size.height * .28; y < size.height * .74; y += 3) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, .7), scanLine);
    }
    lettering.dispose();
  }

  @override
  bool shouldRepaint(_GlitchPainter oldDelegate) =>
      oldDelegate.animation != animation;
}
