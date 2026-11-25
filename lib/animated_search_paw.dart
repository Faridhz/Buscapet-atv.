import 'package:flutter/material.dart';

class AnimatedSearchPaw extends StatefulWidget {
  const AnimatedSearchPaw({
    super.key,
    this.size = 32,
    this.color = Colors.white,
  });
  final double size;
  final Color color;
  @override
  State<AnimatedSearchPaw> createState() => _AnimatedSearchPawState();
}

class _AnimatedSearchPawState extends State<AnimatedSearchPaw>
    with SingleTickerProviderStateMixin {
  late final controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  bool hovered = false;
  bool tapped = false;
  void play() {
    setState(() => tapped = !tapped);
    _update();
  }

  void _update() {
    final active = hovered || tapped;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.value = active ? 1 : 0;
    } else if (active) {
      controller.forward();
    } else {
      controller.reverse();
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'buscaPET: lupa procurando uma pegada',
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        hovered = true;
        _update();
      },
      onExit: (_) {
        hovered = false;
        tapped = false;
        _update();
      },
      child: GestureDetector(
        onTap: play,
        child: SizedBox.square(
          dimension: widget.size * 1.5,
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final progress = controller.value;
              final visible = progress > 0;
              return Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.pets_rounded,
                      size: widget.size,
                      color: widget.color,
                    ),
                  ),
                  if (visible)
                    Transform.translate(
                      offset: Offset(
                        (progress - 1) * widget.size * .3,
                        -widget.size * .12,
                      ),
                      child: Opacity(
                        opacity: progress,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFE3D1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.search_rounded,
                            size: widget.size,
                            color: const Color(0xFF2C221E),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}
