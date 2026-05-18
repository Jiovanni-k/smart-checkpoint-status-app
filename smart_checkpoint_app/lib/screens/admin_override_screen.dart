// lib/screens/admin_override_screen.dart
// Allows admins to override the entrance and exit status of any checkpoint
// directly using dropdown buttons. Changes are written to Firestore immediately
// on dropdown selection — no extra Save button required.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/checkpoint_model.dart';
import '../services/firestore_service.dart';
import '../widgets/status_badge.dart';

class AdminOverrideScreen extends StatelessWidget {
  const AdminOverrideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(title: const Text('Override Status')),
      body: StreamBuilder<List<Checkpoint>>(
        stream: provider.checkpointsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red)),
            );
          }

          final checkpoints = snapshot.data ?? [];
          if (checkpoints.isEmpty) {
            return const Center(
                child: Text('No checkpoints to override.',
                    style: TextStyle(color: Colors.grey)));
          }

          return ListView.builder(
            itemCount: checkpoints.length,
            itemBuilder: (context, index) {
              final cp = checkpoints[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Checkpoint name
                      Text(
                        cp.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Entrance status row with dropdown
                      _StatusOverrideRow(
                        label: 'Entrance',
                        currentStatus: cp.entranceStatus,
                        onChanged: (newStatus) async {
                          try {
                            await firestoreService.updateStatus(
                              checkpointId: cp.id,
                              direction: 'entrance',
                              status: newStatus,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${cp.name} entrance → ${newStatus.label}',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                      ),
                      const SizedBox(height: 8),

                      // Exit status row with dropdown
                      _StatusOverrideRow(
                        label: 'Exit',
                        currentStatus: cp.exitStatus,
                        onChanged: (newStatus) async {
                          try {
                            await firestoreService.updateStatus(
                              checkpointId: cp.id,
                              direction: 'exit',
                              status: newStatus,
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '${cp.name} exit → ${newStatus.label}',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Error: $e'),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

/// A single row showing a direction label, current status badge, and a dropdown.
class _StatusOverrideRow extends StatelessWidget {
  final String label;
  final CheckpointStatus currentStatus;
  final ValueChanged<CheckpointStatus> onChanged;

  const _StatusOverrideRow({
    required this.label,
    required this.currentStatus,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 70,
          child: Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        StatusBadge(status: currentStatus),
        const Spacer(),
        // Dropdown for overriding the status
        DropdownButton<CheckpointStatus>(
          value: currentStatus,
          underline: const SizedBox(),
          items: CheckpointStatus.values.map((s) {
            return DropdownMenuItem(
              value: s,
              child: Row(
                children: [
                  Text(s.emoji),
                  const SizedBox(width: 6),
                  Text(s.label),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) {
            if (val != null && val != currentStatus) {
              onChanged(val);
            }
          },
        ),
      ],
    );
  }
}