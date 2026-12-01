import 'package:material_ui/material_ui.dart';

import 'focus_motion.dart';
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
    final title = Text(
      widget.title,
      style: TextStyle(
        color: FieldColors.text,
        fontSize: interactive ? 17 : 28,
        fontWeight: FontWeight.w600,
        height: 1.15,
      ),
    );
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
          child: interactive
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: title,
                )
              : title,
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
    return ExcludeSemantics(
      child: AspectRatio(
        aspectRatio: 1.5,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset('assets/focus/$name.webp', fit: BoxFit.fill),
            FocusAccent(name),
          ],
        ),
      ),
    );
  }
}
