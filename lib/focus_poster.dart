import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'theme.dart';

class FocusPoster extends StatelessWidget {
  const FocusPoster(this.title, this.illustration, {super.key, this.onTap});

  final String title;
  final String? illustration;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final art = illustration;
    return Semantics(
      header: onTap == null,
      button: onTap != null,
      child: Material(
        color: art == null ? FieldColors.surface : Colors.black,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (art != null) _Illustration(art),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  title,
                  style: TextStyle(
                    color: FieldColors.text,
                    fontSize: onTap == null ? 28 : 17,
                    fontWeight: FontWeight.w600,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Illustration extends StatelessWidget {
  const _Illustration(this.name);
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
                    duration: const Duration(milliseconds: 2400),
                    child: red,
                    builder: (context, progress, child) {
                      // One quiet cycle on entry, ending in the approved composition.
                      final pulse = (1 - math.cos(progress * 2 * math.pi)) / 2;
                      return switch (name) {
                        'rumination' => Transform.rotate(
                          angle: .025 * pulse,
                          child: child,
                        ),
                        'anxiety' => FractionalTranslation(
                          translation: Offset(
                            .012 * math.sin(progress * 4 * math.pi) * pulse,
                            0,
                          ),
                          child: child,
                        ),
                        'low_mood' || 'overload' => FractionalTranslation(
                          translation: Offset(0, .018 * pulse),
                          child: child,
                        ),
                        'judgement' || 'indecision' => Transform.scale(
                          scale: 1 - .025 * pulse,
                          child: child,
                        ),
                        _ => Opacity(opacity: 1 - .32 * pulse, child: child),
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
