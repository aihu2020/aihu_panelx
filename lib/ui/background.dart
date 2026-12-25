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
    final topAlpha = dark ? 0.74 : 0.78;
    final midAlpha = dark ? 0.58 : 0.52;
    final bodyAlpha = dark ? 0.54 : 0.44;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colorScheme.surface.withValues(alpha: topAlpha),
                      colorScheme.surface.withValues(alpha: midAlpha),
                      colorScheme.surface.withValues(alpha: bodyAlpha),
                      colorScheme.surface.withValues(alpha: bodyAlpha),
                    ],
                    stops: const [0.0, 0.16, 0.36, 1.0],
                  ),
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
