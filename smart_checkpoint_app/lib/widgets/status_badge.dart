// lib/widgets/status_badge.dart
// A reusable widget that displays a checkpoint status as a colored circle
// with a text label. Used across multiple screens to ensure visual consistency.
// Green for Open, Red for Closed, Yellow for Crowded.

import 'package:flutter/material.dart';
import '../models/checkpoint_model.dart';

class StatusBadge extends StatelessWidget {
  final CheckpointStatus status;
  final double size;

  const StatusBadge({
    super.key,
    required this.status,
    this.size = 14,
  });

  Color get _color {
    switch (status) {
      case CheckpointStatus.open:
        return Colors.green;
      case CheckpointStatus.closed:
        return Colors.red;
      case CheckpointStatus.crowded:
        return Colors.amber;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Colored circle indicator
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: _color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: _color.withOpacity(0.4),
                blurRadius: 4,
                spreadRadius: 1,
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${status.emoji} ${status.label}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: _color.darken(),
          ),
        ),
      ],
    );
  }
}

// Extension to darken a color slightly for text readability
extension ColorBrightness on Color {
  Color darken([double amount = 0.2]) {
    final hsl = HSLColor.fromColor(this);
    return hsl
        .withLightness((hsl.lightness - amount).clamp(0.0, 1.0))
        .toColor();
  }
}