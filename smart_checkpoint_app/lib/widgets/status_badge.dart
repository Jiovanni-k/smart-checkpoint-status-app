// lib/widgets/status_badge.dart
// A polished pill-shaped chip that displays a checkpoint status with:
//  - Color-coded background, border, and text
//  - Animated pulsing dot for "open" (signals live activity)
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
      duration: const Duration(milliseconds: 900),
    );
    _pulseAnim = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    if (widget.status == CheckpointStatus.open) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(StatusBadge old) {
    super.didUpdateWidget(old);
    if (widget.status == CheckpointStatus.open) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
      _pulseController.value = 1.0;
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
        return AdminColors.statusOpen;
      case CheckpointStatus.closed:
        return AdminColors.statusClosed;
      case CheckpointStatus.crowded:
        return AdminColors.statusCrowded;
    }
  }

  String get _label {
    switch (widget.status) {
      case CheckpointStatus.open:
        return 'Open';
      case CheckpointStatus.closed:
        return 'Closed';
      case CheckpointStatus.crowded:
        return 'Crowded';
    }
  }

  @override
  Widget build(BuildContext context) {
    final double dotSize = widget.compact ? 7 : 9;
    final double fontSize = widget.compact ? 11 : 13;
    final EdgeInsets padding = widget.compact
        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4)
        : const EdgeInsets.symmetric(horizontal: 11, vertical: 6);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: _color.withValues(alpha: 0.30), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Pulsing dot for "open", static for others
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (context, child) => Container(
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
                    color: _color.withValues(alpha: 0.35),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            _label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: _color,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}