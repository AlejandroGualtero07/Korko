import 'dart:math' as math;
import 'package:flutter/material.dart';

class WavyProgressBar extends StatefulWidget {
  final double progress;
  final bool isPlaying;
  final ValueChanged<double>? onSeek;
  final Color activeColor;
  final Color inactiveColor;

  const WavyProgressBar({
    super.key,
    required this.progress,
    required this.isPlaying,
    this.onSeek,
    this.activeColor = const Color(0xFFFF5500),
    this.inactiveColor = Colors.white24,
  });

  @override
  State<WavyProgressBar> createState() => _WavyProgressBarState();
}

class _WavyProgressBarState extends State<WavyProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _phaseController;

  @override
  void initState() {
    super.initState();
    _phaseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.isPlaying) {
      _phaseController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant WavyProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_phaseController.isAnimating) {
      _phaseController.repeat();
    } else if (!widget.isPlaying && _phaseController.isAnimating) {
      _phaseController.stop();
    }
  }

  @override
  void dispose() {
    _phaseController.dispose();
    super.dispose();
  }

  void _updateFromLocalX(BuildContext context, double localX) {
    if (widget.onSeek == null) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || box.size.width <= 0) return;
    final next = (localX / box.size.width).clamp(0.0, 1.0);
    widget.onSeek!(next);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (details) =>
          _updateFromLocalX(context, details.localPosition.dx),
      onHorizontalDragUpdate: (details) =>
          _updateFromLocalX(context, details.localPosition.dx),
      child: SizedBox(
        height: 28,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _phaseController,
          builder: (context, _) {
            return CustomPaint(
              painter: _WavyProgressPainter(
                progress: widget.progress.clamp(0.0, 1.0),
                isPlaying: widget.isPlaying,
                phase: _phaseController.value * 2 * math.pi,
                activeColor: widget.activeColor,
                inactiveColor: widget.inactiveColor,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WavyProgressPainter extends CustomPainter {
  final double progress;
  final bool isPlaying;
  final double phase;
  final Color activeColor;
  final Color inactiveColor;

  _WavyProgressPainter({
    required this.progress,
    required this.isPlaying,
    required this.phase,
    required this.activeColor,
    required this.inactiveColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final splitX = size.width * progress;

    if (splitX < size.width) {
      final inactivePaint = Paint()
        ..color = inactiveColor
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(splitX, centerY),
        Offset(size.width, centerY),
        inactivePaint,
      );
    }

    double endY = centerY;

    if (splitX > 0) {
      final activePaint = Paint()
        ..color = activeColor
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      final wavePath = Path();
      final amplitude = isPlaying ? 4.8 : 0.0;
      const wavelength = 22.0;
      const step = 2.0;

      wavePath.moveTo(0, centerY + amplitude * math.sin(-phase));

      for (double x = step; x <= splitX; x += step) {
        final y = centerY +
            amplitude * math.sin((x / wavelength) * 2 * math.pi - phase);
        wavePath.lineTo(x, y);
      }

      endY = centerY +
          amplitude * math.sin((splitX / wavelength) * 2 * math.pi - phase);
      wavePath.lineTo(splitX, endY);

      canvas.drawPath(wavePath, activePaint);
    }

    final glowPaint = Paint()
      ..color = activeColor.withValues(alpha: 0.28)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(splitX, endY), 9.0, glowPaint);

    final thumbPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(splitX, endY), 5.5, thumbPaint);
  }

  @override
  bool shouldRepaint(covariant _WavyProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isPlaying != isPlaying ||
        oldDelegate.phase != phase ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}