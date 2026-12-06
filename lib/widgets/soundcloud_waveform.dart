import 'package:flutter/material.dart';

class SoundCloudWaveform extends StatelessWidget {
  final double progress;
  final ValueChanged<double>? onSeek;

  const SoundCloudWaveform({
    super.key,
    this.progress = 0.35,
    this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    final List<double> heights = [
      12, 18, 25, 40, 32, 20, 15, 30, 45, 50, 38, 22, 18, 30, 42, 48,
      35, 20, 28, 40, 32, 15, 25, 45, 38, 20, 12, 28, 35, 20, 15, 10,
    ];

    final playedCount = (heights.length * progress.clamp(0.0, 1.0)).round();

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (details) {
        if (onSeek == null) return;
        final box = context.findRenderObject() as RenderBox?;
        if (box == null || box.size.width <= 0) return;
        final tapProgress =
            (details.localPosition.dx / box.size.width).clamp(0.0, 1.0);
        onSeek!(tapProgress);
      },
      child: SizedBox(
        height: 50,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(heights.length, (index) {
            final isPlayed = index < playedCount;
            return Container(
              width: 4,
              height: heights[index],
              decoration: BoxDecoration(
                color: isPlayed ? const Color(0xFFFF5500) : Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      ),
    );
  }
}