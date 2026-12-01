import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:material_ui/material_ui.dart';

class FocusAccent extends StatelessWidget {
  const FocusAccent(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final asset = AssetImage('assets/focus/${name}_red.webp');
    if (MediaQuery.disableAnimationsOf(context)) {
      return Image(image: asset, fit: BoxFit.fill);
    }
    return _AnimatedAccent(key: ValueKey(name), name: name, asset: asset);
  }
}

class _AnimatedAccent extends StatefulWidget {
  const _AnimatedAccent({super.key, required this.name, required this.asset});

  final String name;
  final AssetImage asset;

  @override
  State<_AnimatedAccent> createState() => _AnimatedAccentState();
}

class _AnimatedAccentState extends State<_AnimatedAccent>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );
  late final _imageListener = ImageStreamListener(_setImage);
  ImageStream? _stream;
  ImageInfo? _image;
  ScrollPosition? _position;
  bool _tickerEnabled = false;
  bool _startScheduled = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    final position = Scrollable.maybeOf(context)?.position;
    if (position != _position) {
      _position?.removeListener(_scheduleStart);
      _position = position;
      _position?.addListener(_scheduleStart);
    }
    final stream = widget.asset.resolve(createLocalImageConfiguration(context));
    if (_stream?.key != stream.key) {
      _stream?.removeListener(_imageListener);
      _stream = stream..addListener(_imageListener);
    }
  }

  void _setImage(ImageInfo image, bool synchronousCall) {
    final oldImage = _image;
    setState(() => _image = image);
    if (oldImage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => oldImage.dispose());
    }
  }

  void _scheduleStart() {
    if (_started || _startScheduled || _image == null || !_tickerEnabled) {
      return;
    }
    _startScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startScheduled = false;
      if (!mounted || !_tickerEnabled || !_isVisible()) return;
      _started = true;
      _progress.forward();
    });
  }

  bool _isVisible() {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) return false;
    final RenderObject? viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport is! RenderBox) return true;
    final bounds = MatrixUtils.transformRect(
      box.getTransformTo(viewport),
      Offset.zero & box.size,
    );
    final visible = bounds.intersect(Offset.zero & viewport.size);
    return visible.width > 0 && visible.height >= bounds.height / 2;
  }

  @override
  void dispose() {
    _progress.dispose();
    _position?.removeListener(_scheduleStart);
    _stream?.removeListener(_imageListener);
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image?.image;
    if (image == null) return const SizedBox.expand();
    _scheduleStart();
    return RepaintBoundary(
      child: CustomPaint(
        painter: _AccentPainter(image, widget.name, _progress),
      ),
    );
  }
}

// Coordinates below refer to the original 900 × 600 accent assets.
class _AccentPainter extends CustomPainter {
  _AccentPainter(this.image, this.name, this.progress)
    : super(repaint: progress);

  final ui.Image image;
  final String name;
  final Animation<double> progress;

  static const _art = Rect.fromLTWH(0, 0, 900, 600);
  static const _clockPivot = Offset(628, 232);
  static const _dot = Offset(742, 301);

  late final _source = Rect.fromLTWH(
    0,
    0,
    image.width.toDouble(),
    image.height.toDouble(),
  );
  final _paint = Paint()..filterQuality = FilterQuality.low;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _art.width, size.height / _art.height);
    canvas.clipRect(_art);
    final t = progress.value;
    if (t == 0 || (t == 1 && name != 'procrastination')) {
      _draw(canvas);
    } else {
      switch (name) {
        case 'anxiety':
          _anxiety(canvas, t);
        case 'apathy':
          _apathy(canvas, t);
        case 'low_mood':
          _lowMood(canvas, t);
        case 'rumination':
          _rumination(canvas, t);
        case 'criticism':
          _criticism(canvas, t);
        case 'exhaustion':
          _exhaustion(canvas, t);
        case 'overload':
          _overload(canvas, t);
        case 'procrastination':
          _clock(canvas, t);
        case 'indecision':
          _indecision(canvas, t);
        case 'loneliness':
          _loneliness(canvas, t);
        case 'irritation':
          _irritation(canvas, t);
        case 'judgement':
          _judgement(canvas, t);
        default:
          _draw(canvas);
      }
    }
    canvas.restore();
  }

  void _draw(Canvas canvas, [Paint? paint]) {
    canvas.drawImageRect(image, _source, _art, paint ?? _paint);
  }

  void _anxiety(Canvas canvas, double t) {
    final swell = _pulse(t);
    final time = t * 5 * math.pi;
    _warp(canvas, (point) {
      final phase = time - point.dx / 105 + point.dy / 185;
      final amplitude = swell * (1 - _phase(point.dy, 475, 600));
      return point +
          Offset(5 * math.cos(phase), 25 * math.sin(phase)) * amplitude;
    });
  }

  void _apathy(Canvas canvas, double t) {
    _warp(canvas, (point) {
      final tail = _phase(point.dx, 320, 865);
      final curl = _phase(point.dx, 690, 880);
      final sag = _pulse(t, .05 + .22 * tail, .74 + .26 * tail);
      return point + Offset(-26 * curl * sag, (16 * tail + 31 * curl) * sag);
    });
  }

  void _lowMood(Canvas canvas, double t) {
    final swell = _pulse(t, .04, .98);
    _warp(canvas, (point) {
      final weight = _phase(point.dy, 90, 270);
      final pressure = .7 + .3 * math.cos((point.dx - 390) / 240);
      return point + Offset(0, 28 * weight * pressure * swell);
    });
  }

  void _rumination(Canvas canvas, double t) {
    canvas.saveLayer(_art, Paint());
    _draw(canvas);
    final strength = _pulse(t);
    final shade = const Color(0xff490500).withValues(alpha: .42 * strength);
    final glow = const Color(0xffff7a55).withValues(alpha: .82 * strength);
    canvas.drawRect(
      _art,
      Paint()
        ..blendMode = BlendMode.srcATop
        ..shader = SweepGradient(
          transform: GradientRotation(t * 4 * math.pi),
          colors: [shade, glow, shade, shade],
          stops: const [0, .07, .23, 1],
        ).createShader(_art),
    );
    canvas.restore();
  }

  void _criticism(Canvas canvas, double t) {
    _draw(canvas);
    _trace(canvas, const Offset(473, 110), const Offset(831, 519), t, .02, .54);
    _trace(canvas, const Offset(844, 77), const Offset(474, 482), t, .28, .84);
  }

  void _trace(
    Canvas canvas,
    Offset from,
    Offset to,
    double t,
    double start,
    double end,
  ) {
    final position = _phase(t, start, end);
    if (position == 0 || position == 1) return;
    final direction = (to - from) / (to - from).distance;
    final side = Offset(-direction.dy, direction.dx) * 23;
    final head = from + (to - from) * position;
    const glow = Color(0xffff7656);
    canvas.save();
    canvas.clipPath(_polygon([from - side, to - side, to + side, from + side]));
    canvas.saveLayer(_art, Paint());
    _draw(canvas);
    canvas.drawRect(
      _art,
      Paint()
        ..blendMode = BlendMode.srcIn
        ..shader = ui.Gradient.linear(
          head - direction * 165,
          head + direction * 32,
          [
            glow.withValues(alpha: 0),
            glow.withValues(alpha: .82),
            glow.withValues(alpha: 0),
          ],
          [0, .78, 1],
        ),
    );
    canvas.restore();
    canvas.restore();
  }

  void _exhaustion(Canvas canvas, double t) {
    _warp(canvas, (point) {
      final tail = _phase(point.dx, 300, 880);
      final fall = _pulse(t, .04 + .28 * tail, .70 + .30 * tail);
      return point + Offset(-22 * tail * fall, 54 * tail * fall);
    });
  }

  static final _rays = [
    _polygon(const [
      Offset(-18, -8),
      Offset(52, -8),
      Offset(346, 419),
      Offset(298, 419),
    ]),
    _polygon(const [
      Offset(211, -8),
      Offset(285, -8),
      Offset(376, 354),
      Offset(345, 354),
    ]),
    _polygon(const [
      Offset(445, -8),
      Offset(510, -8),
      Offset(480, 400),
      Offset(450, 400),
    ]),
    _polygon(const [
      Offset(671, -8),
      Offset(745, -8),
      Offset(528, 445),
      Offset(495, 445),
    ]),
    _polygon(const [
      Offset(883, -8),
      Offset(915, -8),
      Offset(915, 82),
      Offset(548, 496),
    ]),
  ];

  void _overload(Canvas canvas, double t) {
    for (final (index, ray) in _rays.indexed) {
      final start = .05 + .115 * index;
      final recoil = _pulse(t, start, start + .39);
      canvas.save();
      canvas.scale(1, 1 - .22 * recoil);
      _drawClipped(canvas, ray);
      canvas.restore();
    }
  }

  static final _shortHand = _polygon(const [
    Offset(550, 181),
    Offset(570, 180),
    Offset(642, 219),
    Offset(635, 249),
    Offset(547, 200),
  ]);
  static final _longHand = _polygon(const [
    Offset(613, 224),
    Offset(707, 130),
    Offset(715, 133),
    Offset(705, 151),
    Offset(645, 241),
    Offset(623, 247),
  ]);
  static final _hub = Path()
    ..addOval(Rect.fromCircle(center: _clockPivot, radius: 14));
  static final _dial = Path()
    ..addOval(Rect.fromCircle(center: const Offset(633, 220), radius: 113));
  static final _rim = _outside(
    Path.combine(
      PathOperation.union,
      Path.combine(PathOperation.union, _shortHand, _longHand),
      _hub,
    ),
  );

  void _clock(Canvas canvas, double t) {
    _drawClipped(canvas, _rim);

    final turn = Curves.easeInOutSine.transform(t);
    canvas.save();
    canvas.clipPath(_dial);
    _rotatingHand(canvas, _longHand, turn * 4 * math.pi);
    _rotatingHand(canvas, _shortHand, turn * math.pi / 3);
    canvas.restore();
    _drawClipped(canvas, _hub);
  }

  void _rotatingHand(Canvas canvas, Path hand, double angle) {
    canvas.save();
    canvas.translate(_clockPivot.dx, _clockPivot.dy);
    canvas.rotate(angle);
    canvas.translate(-_clockPivot.dx, -_clockPivot.dy);
    _drawClipped(canvas, hand);
    canvas.restore();
  }

  void _indecision(Canvas canvas, double t) {
    final left = _pulse(t, .02, .57);
    final right = _pulse(t, .40, .98);
    _warp(canvas, (point) {
      final side = (point.dx - 450) / 450;
      final branch = side < 0 ? left : right;
      final weight = side.abs() * (1 - _phase(point.dy, 205, 320));
      return point + Offset(0, 40 * weight * branch);
    });
  }

  void _loneliness(Canvas canvas, double t) {
    for (final start in [.13, .39]) {
      final distance = _phase(t, start, start + .48);
      if (distance == 0 || distance == 1) continue;
      canvas.drawCircle(
        _dot,
        29 + 82 * Curves.easeOut.transform(distance),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 - 3 * distance
          ..color = const Color(0xfffa2917)
              .withValues(alpha: .58 * _pulse(distance)),
      );
    }
    final scale = 1 + .16 * (_pulse(t, .04, .32) + _pulse(t, .30, .58));
    canvas.save();
    canvas.translate(_dot.dx, _dot.dy);
    canvas.scale(scale);
    canvas.translate(-_dot.dx, -_dot.dy);
    _draw(canvas);
    canvas.restore();
  }

  static final _bolts = [
    _polygon(const [
      Offset(444, 248),
      Offset(462, 143),
      Offset(550, 80),
      Offset(519, 190),
    ]),
    _polygon(const [
      Offset(460, 284),
      Offset(517, 196),
      Offset(716, 110),
      Offset(696, 156),
      Offset(603, 229),
    ]),
    _polygon(const [
      Offset(481, 319),
      Offset(530, 276),
      Offset(648, 274),
      Offset(646, 296),
    ]),
  ];
  static const _boltDirections = [
    Offset(10, -26),
    Offset(32, -19),
    Offset(23, -4),
  ];

  void _irritation(Canvas canvas, double t) {
    for (final (index, bolt) in _bolts.indexed) {
      final start = .10 + .09 * index;
      final kick =
          _pulse(t, start, start + .22) +
          .56 * _pulse(t, start + .36, start + .58);
      final shift = _boltDirections[index] * kick;
      canvas.save();
      canvas.translate(shift.dx, shift.dy);
      _drawClipped(canvas, bolt);
      canvas.restore();
    }
  }

  static Path _eyeOpening([double openness = 1]) {
    double y(double value) => 190 + (value - 190) * openness;
    return Path()
      ..moveTo(30, y(185))
      ..cubicTo(158, y(120), 310, y(73), 445, y(73))
      ..cubicTo(577, y(73), 731, y(119), 865, y(178))
      ..cubicTo(732, y(210), 586, y(270), 450, y(271))
      ..cubicTo(307, y(270), 162, y(229), 30, y(185))
      ..close();
  }

  static final _eyelids = _outside(_eyeOpening());
  static final _closedLid = Path()
    ..moveTo(30, 188)
    ..cubicTo(236, 190, 335, 199, 450, 199)
    ..cubicTo(584, 199, 751, 190, 865, 186);

  void _judgement(Canvas canvas, double t) {
    final blink = math.max(
      _blink(t, .28, .35, .37, .49),
      .88 * _blink(t, .64, .70, .71, .81),
    );
    if (blink == 0) {
      _draw(canvas);
      return;
    }

    final openness = 1 - .96 * blink;
    // The eyelids close over the iris while it stays in place.
    canvas.save();
    canvas.clipPath(_eyeOpening(openness), doAntiAlias: false);
    _draw(canvas);
    canvas.restore();

    canvas.save();
    canvas.translate(0, 190);
    canvas.scale(1, openness);
    canvas.translate(0, -190);
    _drawClipped(canvas, _eyelids);
    canvas.restore();

    canvas.drawPath(
      _closedLid,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5 + 6 * blink
        ..color = const Color(0xffdb190a)
            .withValues(alpha: _phase(blink, .77, 1)),
    );
  }

  void _drawClipped(Canvas canvas, Path path) {
    canvas.save();
    canvas.clipPath(path, doAntiAlias: false);
    _draw(canvas);
    canvas.restore();
  }

  static Path _outside(Path inside) =>
      Path.combine(PathOperation.difference, Path()..addRect(_art), inside);

  void _warp(Canvas canvas, Offset Function(Offset) deform) {
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      _mesh.map(deform).toList(growable: false),
      textureCoordinates: _mesh,
      indices: _meshIndices,
    );
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      (Matrix4.identity()
            ..scaleByDouble(900 / image.width, 600 / image.height, 1, 1))
          .storage,
      filterQuality: FilterQuality.low,
    );
    canvas.drawVertices(vertices, BlendMode.src, Paint()..shader = shader);
    shader.dispose();
  }

  // Shared UVs for a mesh with 30-pixel spacing. Only positions change per frame.
  static const _columns = 31;
  static const _rows = 21;
  static final _mesh = [
    for (var y = 0; y < _rows; y++)
      for (var x = 0; x < _columns; x++) Offset(30.0 * x, 30.0 * y),
  ];
  static final _meshIndices = [
    for (var y = 0; y < _rows - 1; y++)
      for (var x = 0; x < _columns - 1; x++) ...[
        y * _columns + x,
        y * _columns + x + 1,
        (y + 1) * _columns + x,
        y * _columns + x + 1,
        (y + 1) * _columns + x + 1,
        (y + 1) * _columns + x,
      ],
  ];

  @override
  bool shouldRepaint(_AccentPainter oldDelegate) =>
      image != oldDelegate.image ||
      name != oldDelegate.name ||
      progress != oldDelegate.progress;
}

Path _polygon(List<Offset> points) => Path()..addPolygon(points, true);

double _phase(double t, double start, double end) =>
    ((t - start) / (end - start)).clamp(0, 1);

double _pulse(double t, [double start = 0, double end = 1]) =>
    (1 - math.cos(_phase(t, start, end) * 2 * math.pi)) / 2;

double _blink(double t, double start, double shut, double open, double end) =>
    Curves.easeIn.transform(_phase(t, start, shut)) *
    (1 - Curves.easeOutCubic.transform(_phase(t, open, end)));
