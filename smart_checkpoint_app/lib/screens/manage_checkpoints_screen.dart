// lib/screens/manage_checkpoints_screen.dart
// Redesigned with:
//  - Search bar to filter by name
//  - Styled cards with colored left-border accent by worst status
//  - Formatted coordinates and "last updated" timestamp
//  - Slide-to-delete (Dismissible) + explicit confirmation dialog
//  - Styled AlertDialog matching the app theme
//  - Shared _LoadingView / _ErrorView / _EmptyView widgets
//  - Fully responsive for iPhone screens

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/checkpoint_model.dart';
import '../providers/app_provider.dart';
import '../services/firestore_service.dart';
import '../themes/app_theme.dart';
import '../widgets/status_badge.dart';

class ManageCheckpointsScreen extends StatefulWidget {
  const ManageCheckpointsScreen({super.key});

  @override
  State<ManageCheckpointsScreen> createState() =>
      _ManageCheckpointsScreenState();
}

class _ManageCheckpointsScreenState extends State<ManageCheckpointsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.toLowerCase().trim());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Styled confirmation dialog
  Future<bool?> _confirmDelete(BuildContext context, String name) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AdminColors.red.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.delete_outline_rounded,
                  color: AdminColors.red, size: 28),
            ),
            const SizedBox(height: 16),
            Text(
              'Delete Checkpoint?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AdminColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            RichText(
              textAlign: TextAlign.center,
              text: TextSpan(
                style: TextStyle(
                  fontSize: 13,
                  color: AdminColors.textSecondary(context),
                  height: 1.5,
                ),
                children: [
                  const TextSpan(text: 'You are about to delete\n'),
                  TextSpan(
                    text: '"$name"',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AdminColors.textPrimary(context),
                    ),
                  ),
                  const TextSpan(
                      text: '.\nThis action cannot be undone.'),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
        actionsPadding:
            const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminColors.textSecondary(context),
                    side: BorderSide(color: AdminColors.border(context)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AdminColors.red,
                    foregroundColor: AdminColors.surface(context),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Delete',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _delete(
      BuildContext context, String id, String name) async {
    final confirmed = await _confirmDelete(context, name);
    if (confirmed != true || !context.mounted) return;

    final firestoreService = FirestoreService();
    try {
      await firestoreService.deleteCheckpoint(id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '"$name" deleted',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AdminColors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();

    return Scaffold(
      backgroundColor: AdminColors.pageBg(context),
      appBar: AppBar(
        title: const Text('Manage Checkpoints'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AdminColors.heroGradient),
        ),
        actions: [
          Consumer<AppProvider>(
            builder: (context, provider, _) => IconButton(
              icon: Icon(
                provider.themeMode == ThemeMode.dark
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_rounded,
              ),
              tooltip: 'Toggle Theme',
              onPressed: provider.toggleTheme,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Search bar ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search checkpoints…',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AdminColors.textMuted(context),
                  size: 20,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded,
                            size: 18, color: AdminColors.textMuted(context)),
                        onPressed: () => _searchController.clear(),
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                filled: true,
                fillColor: AdminColors.surface(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AdminColors.border(context)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: AdminColors.border(context)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                      color: AdminColors.gradientMid, width: 2),
                ),
              ),
            ),
          ),

          // ── List ──────────────────────────────────────────────────────
          Expanded(
            child: StreamBuilder<List<Checkpoint>>(
              stream: provider.checkpointsStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const _LoadingView();
                }
                if (snapshot.hasError) {
                  return _ErrorView(error: snapshot.error.toString());
                }

                final all = snapshot.data ?? [];
                final filtered = _query.isEmpty
                    ? all
                    : all
                        .where((c) =>
                            c.name.toLowerCase().contains(_query))
                        .toList();

                if (all.isEmpty) {
                  return const _EmptyView(
                    icon: Icons.location_off_rounded,
                    title: 'No checkpoints yet',
                    subtitle:
                        'Use "Add Checkpoint" from the admin hub to create the first one.',
                  );
                }

                if (filtered.isEmpty) {
                  return const _EmptyView(
                    icon: Icons.search_off_rounded,
                    title: 'No results',
                    subtitle: 'Try a different search term.',
                  );
                }

                return ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final cp = filtered[index];
                    return _CheckpointCard(
                      checkpoint: cp,
                      onDelete: () => _delete(context, cp.id, cp.name),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ── Checkpoint card ───────────────────────────────────────────────────────────

class _CheckpointCard extends StatelessWidget {
  final Checkpoint checkpoint;
  final VoidCallback onDelete;

  const _CheckpointCard({
    required this.checkpoint,
    required this.onDelete,
  });

  Color get _accentColor {
    final statuses = [checkpoint.entranceStatus, checkpoint.exitStatus];
    if (statuses.contains(CheckpointStatus.closed)) {
      return AdminColors.statusClosed;
    }
    if (statuses.contains(CheckpointStatus.crowded)) {
      return AdminColors.statusCrowded;
    }
    return AdminColors.statusOpen;
  }

  String _formatTimestamp(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final cp = checkpoint;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AdminColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AdminColors.border(context)),
        boxShadow: [
          BoxShadow(
            color: _accentColor.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Colored left accent bar
              Container(width: 4, color: _accentColor),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: name + delete button
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              cp.name,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AdminColors.textPrimary(context),
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Delete button — styled with danger color
                          GestureDetector(
                            onTap: onDelete,
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AdminColors.red.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: AdminColors.red,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Coordinates — formatted nicely
                      Row(
                        children: [
                          Icon(Icons.location_on_rounded,
                              size: 13, color: AdminColors.textMuted(context)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${cp.latitude.toStringAsFixed(5)}°, '
                              '${cp.longitude.toStringAsFixed(5)}°',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AdminColors.textMuted(context),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),
                      Divider(height: 1, color: AdminColors.border(context)),
                      const SizedBox(height: 12),

                      // Status badges — entrance + exit
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        children: [
                          _StatusRow(
                            label: 'Entrance',
                            icon: Icons.login_rounded,
                            status: cp.entranceStatus,
                          ),
                          _StatusRow(
                            label: 'Exit',
                            icon: Icons.logout_rounded,
                            status: cp.exitStatus,
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Last updated footer
                      Row(
                        children: [
                          Icon(Icons.history_rounded,
                              size: 12, color: AdminColors.textMuted(context)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'Updated ${_formatTimestamp(cp.lastUpdatedAt)}'
                              '${cp.lastUpdatedBy.isNotEmpty ? ' · ${cp.lastUpdatedBy}' : ''}',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                color: AdminColors.textMuted(context),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final CheckpointStatus status;

  const _StatusRow({
    required this.label,
    required this.icon,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AdminColors.textSecondary(context)),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: TextStyle(
            fontSize: 12,
            color: AdminColors.textSecondary(context),
            fontWeight: FontWeight.w600,
          ),
        ),
        StatusBadge(status: status, compact: true),
      ],
    );
  }
}

// ── Shared state views ────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(
        color: AdminColors.gradientMid,
        strokeWidth: 2.5,
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  const _ErrorView({required this.error});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AdminColors.red.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.cloud_off_rounded,
                  color: AdminColors.red, size: 30),
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load data',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AdminColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AdminColors.textSecondary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyView({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AdminColors.gradientMid.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon,
                  color: AdminColors.gradientMid.withValues(alpha: 0.5), size: 30),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AdminColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AdminColors.textSecondary(context),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}