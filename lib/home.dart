import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'copy.dart';
import 'point_field.dart';
import 'theme.dart';

class QuietFieldHome extends StatelessWidget {
  const QuietFieldHome({super.key, required this.name});

  final String name;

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
    final fieldHeight = math.min(bounds.maxWidth * .62, bounds.maxHeight * .32);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 22, inset, 16),
          sliver: SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HomeHeader(name: name),
                const SizedBox(height: 28),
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
                      fontSize: (bounds.maxWidth * .10).clamp(38.0, 56.0),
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
                const SizedBox(height: 32),
                const Spacer(),
                const _HomeAction(primary: true),
                const SizedBox(height: 20),
                const Divider(height: 1, thickness: 1, color: FieldColors.line),
                const _HomeAction(primary: false),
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
  const _HomeAction({required this.primary});

  final bool primary;

  @override
  Widget build(BuildContext context) {
    final color = primary ? FieldColors.background : FieldColors.muted;
    // Both destinations are outside the first visual checkpoint.
    return Semantics(
      button: true,
      enabled: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: primary ? FieldColors.button : null,
          borderRadius: BorderRadius.circular(50),
        ),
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
                    primary ? HomeCopy.write : HomeCopy.entries,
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
    );
  }
}
