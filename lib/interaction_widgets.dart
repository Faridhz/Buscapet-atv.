import 'package:flutter/material.dart';

const interactionDuration = Duration(milliseconds: 200);

void showActionFeedback(BuildContext context, String message) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
}

class InteractiveSurface extends StatefulWidget {
  const InteractiveSurface({super.key, required this.child});
  final Widget child;
  @override
  State<InteractiveSurface> createState() => _InteractiveSurfaceState();
}

class _InteractiveSurfaceState extends State<InteractiveSurface> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => hovered = true),
    onExit: (_) => setState(() => hovered = false),
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : interactionDuration,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: hovered
            ? [
                const BoxShadow(
                  color: Colors.black12,
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: widget.child,
    ),
  );
}

class SoftEntrance extends StatelessWidget {
  const SoftEntrance({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : interactionDuration,
    builder: (context, value, child) => Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 6 * (1 - value)),
        child: child,
      ),
    ),
    child: child,
  );
}
