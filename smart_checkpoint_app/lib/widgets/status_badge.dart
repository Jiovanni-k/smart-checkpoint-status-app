// lib/widgets/status_badge.dart
// A polished pill-shaped chip that displays a checkpoint status with:
//  - Color-coded background, border, and text
//  - Animated pulsing dot for "open" (signals live activity)
//  - Flashing alert effects for "closed" and "crowded" to represent reality
//  - Adaptive size (compact mode for dense lists, default for cards)

import 'package:flutter/material.dart';
import '../models/checkpoint_model.dart';
import '../themes/app_theme.dart';

class StatusBadge extends StatefulWidget {
  final CheckpointStatus status;

  /// compact = small pill for table/list rows
  /// large = bigger pill for card-style layouts
  final bool compact;

  const StatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  @override
  State<StatusBadge> createState() => _StatusBadgeState();
}

class _StatusBadgeState extends State<StatusBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700), // Faster pulse for urgency
    );
    _pulseAnim = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(StatusBadge old) {
    super.didUpdateWidget(old);
    if (!_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color get _color {
    switch (widget.status) {
      case CheckpointStatus.open:
        return const Color(0xFF00E676); // High-vis Neon Green
      case CheckpointStatus.closed:
        return const Color(0xFFFF1744); // High-vis Neon Red
      case CheckpointStatus.crowded:
        return const Color(0xFFFFD600); // High-vis Neon Yellow
    }
  }

  String get _label {
    switch (widget.status) {
      case CheckpointStatus.open:
        return 'OPEN';
      case CheckpointStatus.closed:
        return 'CLOSED';
      case CheckpointStatus.crowded:
        return 'CROWDED';
    }
  }

  @override
  Widget build(BuildContext context) {
    final double dotSize = widget.compact ? 6 : 8;
    final double fontSize = widget.compact ? 10 : 12;
    final EdgeInsets padding = widget.compact
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 6);

    return AnimatedBuilder(
      animation: _pulseAnim,
      builder: (context, child) {
        // Calculate dynamic alphas based on status urgency
        double bgAlpha = 0.10;
        double borderAlpha = 0.30;
        double textAlpha = 1.0;

        if (widget.status == CheckpointStatus.closed) {
          bgAlpha = 0.15 + (_pulseAnim.value * 0.15); // Flashing red background
          borderAlpha = 0.4 + (_pulseAnim.value * 0.6);
        } else if (widget.status == CheckpointStatus.crowded) {
          bgAlpha = 0.10 + (_pulseAnim.value * 0.10); // Warning amber pulse
          borderAlpha = 0.3 + (_pulseAnim.value * 0.4);
        }

        return Container(
          padding: padding,
          decoration: BoxDecoration(
            color: _color.withValues(alpha: bgAlpha),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: _color.withValues(alpha: borderAlpha), width: widget.status == CheckpointStatus.closed ? 1.5 : 1),
            boxShadow: widget.status != CheckpointStatus.open ? [
              BoxShadow(
                color: _color.withValues(alpha: _pulseAnim.value * 0.25),
                blurRadius: 8,
                spreadRadius: 1,
              )
            ] : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pulsing dot indicator
              Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 
                    widget.status == CheckpointStatus.open
                        ? _pulseAnim.value
                        : 1.0,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _color.withValues(alpha: widget.status == CheckpointStatus.open ? _pulseAnim.value * 0.6 : 0.4),
                      blurRadius: widget.status == CheckpointStatus.open ? 6 : 3,
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _label,
                style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  color: _color.withValues(alpha: textAlpha),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}