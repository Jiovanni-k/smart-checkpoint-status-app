import 'package:flutter/material.dart';

import '../models/checkpoint_model.dart';
import '../services/firestore_service.dart';

void showCheckpointBottomSheet(
  BuildContext context,
  Checkpoint checkpoint, {
  bool isAdmin = false,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) =>
        _CheckpointBottomSheet(checkpoint: checkpoint, isAdmin: isAdmin),
  );
}

class _CheckpointBottomSheet extends StatefulWidget {
  final Checkpoint checkpoint;
  final bool isAdmin;
  const _CheckpointBottomSheet({required this.checkpoint, required this.isAdmin});

  @override
  State<_CheckpointBottomSheet> createState() => _CheckpointBottomSheetState();
}

class _CheckpointBottomSheetState extends State<_CheckpointBottomSheet> {
  late CheckpointStatus _entranceStatus;
  late CheckpointStatus _exitStatus;
  bool _entranceLoading = false;
  bool _exitLoading = false;

  @override
  void initState() {
    super.initState();
    _entranceStatus = widget.checkpoint.entranceStatus;
    _exitStatus = widget.checkpoint.exitStatus;
  }


  Future<void> _updateStatus(String direction, CheckpointStatus status) async {
    final isEntrance = direction == 'entrance';

    setState(() {
      if (isEntrance) { _entranceLoading = true; }
      else { _exitLoading = true; }
    });

    try {
      await FirestoreService().updateStatus(
        checkpointId: widget.checkpoint.id,
        direction: direction,
        status: status,
      );

      if (!mounted) return;

      setState(() {
        if (isEntrance) { _entranceStatus = status; }
        else { _exitStatus = status; }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${isEntrance ? "Entrance" : "Exit"} updated to ${status.label} ✅',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          if (isEntrance) { _entranceLoading = false; }
          else { _exitLoading = false; }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: 16 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.checkpoint.name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _StatusSection(label: 'Entrance', status: _entranceStatus),
            const SizedBox(height: 12),
            _StatusSection(label: 'Exit', status: _exitStatus),
            if (widget.isAdmin) ...[
              const SizedBox(height: 20),
              _StatusButtonsRow(
                title: 'Entrance',
                currentStatus: _entranceStatus,
                isLoading: _entranceLoading,
                onSelect: (s) => _updateStatus('entrance', s),
              ),
              const SizedBox(height: 12),
              _StatusButtonsRow(
                title: 'Exit',
                currentStatus: _exitStatus,
                isLoading: _exitLoading,
                onSelect: (s) => _updateStatus('exit', s),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusSection extends StatelessWidget {
  final String label;
  final CheckpointStatus status;

  const _StatusSection({required this.label, required this.status});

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
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: _color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                status.label,
                style: TextStyle(color: _color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusButtonsRow extends StatelessWidget {
  final String title;
  final CheckpointStatus currentStatus;
  final bool isLoading;
  final void Function(CheckpointStatus) onSelect;

  const _StatusButtonsRow({
    required this.title,
    required this.currentStatus,
    required this.isLoading,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: _StatusActionButton(
                  label: 'Open',
                  selected: currentStatus == CheckpointStatus.open,
                  onPressed: () => onSelect(CheckpointStatus.open),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatusActionButton(
                  label: 'Closed',
                  selected: currentStatus == CheckpointStatus.closed,
                  onPressed: () => onSelect(CheckpointStatus.closed),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatusActionButton(
                  label: 'Crowded',
                  selected: currentStatus == CheckpointStatus.crowded,
                  onPressed: () => onSelect(CheckpointStatus.crowded),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _StatusActionButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  const _StatusActionButton({
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  Color get _accent {
    switch (label) {
      case 'Open':
        return Colors.green;
      case 'Closed':
        return Colors.red;
      case 'Crowded':
        return Colors.amber;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? _accent : Colors.grey.shade200,
        foregroundColor: selected ? Colors.white : Colors.black87,
        elevation: selected ? 2 : 0,
        side: BorderSide(color: selected ? _accent : Colors.grey.shade400),
        padding: const EdgeInsets.symmetric(vertical: 14),
      ),
      child: Text(label),
    );
  }
}
