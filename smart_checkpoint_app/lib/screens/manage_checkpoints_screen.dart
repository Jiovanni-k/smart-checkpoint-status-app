// lib/screens/manage_checkpoints_screen.dart
// Shows all checkpoints in a live real-time list. Admins can delete checkpoints
// from here. Each item shows current status badges and coordinates.
// Uses StreamBuilder so the list updates instantly when any change happens in Firestore.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/checkpoint_model.dart';
import '../services/firestore_service.dart';
import '../widgets/status_badge.dart';

class ManageCheckpointsScreen extends StatelessWidget {
  const ManageCheckpointsScreen({super.key});

  /// Shows a confirmation dialog before deleting.
  /// Returns true if the user confirms, false if they cancel.
  Future<bool?> _confirmDelete(BuildContext context, String name) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Checkpoint'),
        content: Text(
          'Are you sure you want to delete "$name"?\n\nThis action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    final firestoreService = FirestoreService();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Checkpoints'),
      ),
      body: StreamBuilder<List<Checkpoint>>(
        stream: provider.checkpointsStream,
        builder: (context, snapshot) {
          // Loading state
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Error state
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading checkpoints:\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red),
                  ),
                ],
              ),
            );
          }

          // Empty state
          final checkpoints = snapshot.data ?? [];
          if (checkpoints.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.location_off_outlined,
                      size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No checkpoints yet.',
                    style: TextStyle(color: Colors.grey, fontSize: 16),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Use "Add Checkpoint" to create the first one.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            );
          }

          // Data state: show the list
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
                      // Header row: name + delete button
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              cp.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          // Delete button — always shows confirmation dialog first
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            tooltip: 'Delete checkpoint',
                            onPressed: () async {
                              final confirmed =
                                  await _confirmDelete(context, cp.name);
                              if (confirmed == true) {
                                try {
                                  await firestoreService
                                      .deleteCheckpoint(cp.id);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                            '"${cp.name}" deleted'),
                                      ),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text('Error: $e'),
                                        backgroundColor: Colors.red,
                                      ),
                                    );
                                  }
                                }
                              }
                            },
                          ),
                        ],
                      ),

                      // Coordinates
                      Text(
                        '${cp.latitude.toStringAsFixed(5)}, ${cp.longitude.toStringAsFixed(5)}',
                        style: TextStyle(
                            color: Colors.grey[600], fontSize: 12),
                      ),
                      const SizedBox(height: 12),

                      // Status badges row
                      Row(
                        children: [
                          const Text('Entrance: ',
                              style: TextStyle(fontSize: 13)),
                          StatusBadge(status: cp.entranceStatus),
                          const SizedBox(width: 16),
                          const Text('Exit: ',
                              style: TextStyle(fontSize: 13)),
                          StatusBadge(status: cp.exitStatus),
                        ],
                      ),

                      // Last updated info
                      const SizedBox(height: 8),
                      Text(
                        'Last updated by: ${cp.lastUpdatedBy}',
                        style: TextStyle(
                            color: Colors.grey[500], fontSize: 11),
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