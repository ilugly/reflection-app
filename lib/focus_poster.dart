import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class FocusPoster extends StatefulWidget {
  const FocusPoster(
    this.title,
    this.illustration, {
    super.key,
    this.onTap,
    this.maxArtHeight = double.infinity,
  });

  final String title;
  final String illustration;
  final VoidCallback? onTap;
  final double maxArtHeight;

  @override
  State<FocusPoster> createState() => _FocusPosterState();
}

class _FocusPosterState extends State<FocusPoster> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    final motion = !MediaQuery.disableAnimationsOf(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: widget.maxArtHeight),
            child: FocusArtwork(widget.illustration),
          ),
        ),
        Container(
          alignment: AlignmentDirectional.centerStart,
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: interactive ? 8 : 12,
          ),
          child: Text(
            widget.title,
            style: TextStyle(
              color: FieldColors.text,
              fontSize: interactive ? 17 : 28,
              fontWeight: FontWeight.w600,
              height: 1.15,
            ),
          ),
        ),
      ],
    );
    final poster = Material(
      color: Colors.black,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: interactive
          ? InkWell(
              onTap: widget.onTap,
              onHighlightChanged: (pressed) {
                setState(() => _pressed = pressed);
              },
              child: content,
            )
          : content,
    );
    if (!interactive) return Semantics(header: true, child: poster);

    return AnimatedScale(
      scale: motion && _pressed ? .96 : 1,
      duration: motion ? const Duration(milliseconds: 150) : Duration.zero,
      curve: Curves.easeOutCubic,
      child: MergeSemantics(child: Semantics(button: true, child: poster)),
    );
  }
}

class FocusArtwork extends StatelessWidget {
  const FocusArtwork(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final red = Image.asset('assets/focus/${name}_red.webp', fit: BoxFit.fill);
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.5,
        child: RepaintBoundary(
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/focus/$name.webp', fit: BoxFit.fill),
                if (MediaQuery.disableAnimationsOf(context))
                  red
                else
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.0, end: 1.0),
                    duration: const Duration(milliseconds: 1700),
                    child: red,
                    builder: (context, progress, child) {
                      // Return to the resting composition after one cycle.
                      final pulse = (1 - math.cos(progress * 2 * math.pi)) / 2;
                      return switch (name) {
                        'rumination' => Transform.rotate(
                          angle: .11 * pulse,
                          child: child,
                        ),
                        'procrastination' => Transform.rotate(
                          alignment: const Alignment(.4, -.23),
                          angle: .16 * pulse,
                          child: child,
                        ),
                        'anxiety' || 'irritation' => FractionalTranslation(
                          translation: Offset(
                            .04 * math.sin(progress * 6 * math.pi) * pulse,
                            0,
                          ),
                          child: child,
                        ),
                        'exhaustion' => FractionalTranslation(
                          translation: Offset(.06 * pulse, .02 * pulse),
                          child: child,
                        ),
                        'low_mood' || 'overload' => FractionalTranslation(
                          translation: Offset(0, .06 * pulse),
                          child: child,
                        ),
                        _ => Transform.scale(
                          scale: 1 - .09 * pulse,
                          child: Opacity(
                            opacity: 1 - .32 * pulse,
                            child: child,
                          ),
                        ),
                      };
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
