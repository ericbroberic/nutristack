import 'package:flutter/material.dart';

import '../../../theme/ns_tokens.dart';

class DetectionFrame extends StatelessWidget {
  const DetectionFrame({super.key, required this.locked});
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final ns = context.ns;
    final color = locked ? ns.accent : Colors.white.withOpacity(0.8);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: const Cubic(0.2, 0, 0, 1.2),
      transform: Matrix4.identity()..scale(locked ? 1.02 : 1.0),
      transformAlignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border.all(width: 3, color: color),
        borderRadius: BorderRadius.circular(14),
        boxShadow: locked
            ? const [
                BoxShadow(
                  color: Color(0x4DE07A2D), // ember-500 @ 30%
                  blurRadius: 40,
                ),
                BoxShadow(
                  color: Color(0x26E07A2D), // ember-500 @ 15%
                  spreadRadius: 3,
                ),
              ]
            : const [],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -2,
            left: -2,
            child: _CornerTick(corner: _Corner.topLeft, color: color),
          ),
          Positioned(
            top: -2,
            right: -2,
            child: _CornerTick(corner: _Corner.topRight, color: color),
          ),
          Positioned(
            bottom: -2,
            left: -2,
            child: _CornerTick(corner: _Corner.bottomLeft, color: color),
          ),
          Positioned(
            bottom: -2,
            right: -2,
            child: _CornerTick(corner: _Corner.bottomRight, color: color),
          ),
        ],
      ),
    );
  }
}

enum _Corner { topLeft, topRight, bottomLeft, bottomRight }

class _CornerTick extends StatelessWidget {
  const _CornerTick({required this.corner, required this.color});
  final _Corner corner;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(
        painter: _CornerTickPainter(corner: corner, color: color),
      ),
    );
  }
}

class _CornerTickPainter extends CustomPainter {
  _CornerTickPainter({required this.corner, required this.color});
  final _Corner corner;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.butt
      ..style = PaintingStyle.stroke;
    final w = size.width;
    final h = size.height;
    const r = 10.0;
    final path = Path();
    switch (corner) {
      case _Corner.topLeft:
        path.moveTo(0, h);
        path.lineTo(0, r);
        path.arcToPoint(const Offset(r, 0), radius: const Radius.circular(r));
        path.lineTo(w, 0);
        break;
      case _Corner.topRight:
        path.moveTo(0, 0);
        path.lineTo(w - r, 0);
        path.arcToPoint(Offset(w, r), radius: const Radius.circular(r));
        path.lineTo(w, h);
        break;
      case _Corner.bottomLeft:
        path.moveTo(0, 0);
        path.lineTo(0, h - r);
        path.arcToPoint(Offset(r, h), radius: const Radius.circular(r));
        path.lineTo(w, h);
        break;
      case _Corner.bottomRight:
        path.moveTo(0, h);
        path.lineTo(w - r, h);
        path.arcToPoint(Offset(w, h - r), radius: const Radius.circular(r));
        path.lineTo(w, 0);
        break;
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CornerTickPainter old) =>
      old.color != color || old.corner != corner;
}
