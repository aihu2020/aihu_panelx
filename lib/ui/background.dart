import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

const appBackgroundAsset = 'assets/images/background.jpg';

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final dark = colorScheme.brightness == Brightness.dark;
    final veilAlpha = dark ? 0.54 : 0.42;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  color: colorScheme.surface.withValues(alpha: veilAlpha),
                ),
                child: Image.asset(
                  appBackgroundAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
