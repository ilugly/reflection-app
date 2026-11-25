import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

// A static ribbon of dust. Its position and grain stay fixed across rebuilds.
class PointField extends CustomPainter {
  const PointField();

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(2511);
    final grain = Paint();
    for (var i = 0; i < 9400; i++) {
      final t = random.nextDouble();
      final depth = random.nextDouble() * 2 - 1;
      final dust = random.nextDouble() + random.nextDouble() - 1;
      final bend = math.sin(2 * math.pi * (t - .02));
      final crest = math.exp(-math.pow((t - .56) / .18, 2));
      final fade = math.pow(math.sin(math.pi * t), .8).toDouble();
      final width = .025 + .10 * fade + .23 * crest;
      // A dense fold runs through the middle, with a looser outer edge.
      final fold = math.sin((t - .48) * math.pi * 2) * .56;
      final layer = i.isEven ? depth : fold + dust * .42;
      final x = .045 + .91 * t + layer * (.028 + .035 * crest);
      final y =
          .51 +
          .21 * bend -
          .08 * crest +
          width * layer +
          (.025 + .10 * fade) * dust;
      final light =
          fade *
          (.26 + .74 * random.nextDouble()) *
          (.75 + .25 * math.cos(depth * math.pi));
      grain.color = FieldColors.text.withValues(alpha: light);
      final radius = size.width * (.00065 + .002 * random.nextDouble());
      canvas.drawCircle(Offset(x * size.width, y * size.height), radius, grain);
    }
    canvas.drawCircle(
      Offset(size.width * .65, size.height * .35),
      size.width * .0075,
      Paint()..color = FieldColors.accent,
    );
  }

  @override
  bool shouldRepaint(PointField oldDelegate) => false;
}
