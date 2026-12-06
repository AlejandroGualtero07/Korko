import 'dart:ui';
import 'package:flutter/material.dart';

class AppleLyricsView extends StatefulWidget {
  final List<String> lines;
  final int activeIndex;
  final bool enableGlass;
  final ValueChanged<int>? onSelectLine;

  const AppleLyricsView({
    super.key,
    required this.lines,
    required this.activeIndex,
    required this.enableGlass,
    this.onSelectLine,
  });

  @override
  State<AppleLyricsView> createState() => _AppleLyricsViewState();
}

class _AppleLyricsViewState extends State<AppleLyricsView> {
  final ScrollController _scrollController = ScrollController();
  static const double _estimatedItemExtent = 54.0;

  @override
  void didUpdateWidget(covariant AppleLyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) {
      _scrollToActiveLine();
    }
  }

  void _scrollToActiveLine() {
    if (!_scrollController.hasClients || widget.lines.isEmpty) return;
    final targetOffset = (widget.activeIndex * _estimatedItemExtent) - 56.0;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final clamped = targetOffset.clamp(0.0, maxExtent);

    _scrollController.animateTo(
      clamped,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.lines.isEmpty) {
      return const Center(
        child: Text(
          'Sin letras disponibles',
          style: TextStyle(color: Colors.white54, fontSize: 15),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: widget.lines.length,
      itemBuilder: (context, index) {
        final isActive = index == widget.activeIndex;
        final distance = (index - widget.activeIndex).abs();
        final opacity = isActive
            ? 1.0
            : (0.65 - (distance * 0.12)).clamp(0.18, 0.65);

        Widget textWidget = AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          style: TextStyle(
            fontSize: isActive ? 25 : 21,
            fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
            height: 1.35,
            letterSpacing: -0.4,
            color: Colors.white.withValues(alpha: opacity),
          ),
          child: Text(
            widget.lines[index],
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );

        if (widget.enableGlass && !isActive && distance >= 2) {
          textWidget = ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 1.4, sigmaY: 1.4),
            child: textWidget,
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onSelectLine?.call(index),
          child: SizedBox(
            height: _estimatedItemExtent,
            width: double.infinity,
            child: Align(
              alignment: Alignment.centerLeft,
              child: textWidget,
            ),
          ),
        );
      },
    );
  }
}