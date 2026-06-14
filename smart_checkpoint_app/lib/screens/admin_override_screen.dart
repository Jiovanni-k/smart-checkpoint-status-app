// lib/screens/admin_override_screen.dart
// Redesigned override screen with:
//  - Search bar to filter checkpoints by name
//  - Styled cards with colored left-border accent
//  - Segmented pill selector (Open / Crowded / Closed) replacing raw DropdownButton
//  - Save indicator per-row during Firestore write
//  - Snackbar with undo action (10-second window)
//  - Fully responsive for iPhone screens

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/checkpoint_model.dart';
import '../providers/app_provider.dart';
import '../services/firestore_service.dart';
import '../themes/app_theme.dart';
import '../widgets/status_badge.dart';

// ── Background Hazard Painter ─────────────────────────────────────────────────
class HazardPainter extends CustomPainter {
  final Color color;
  final double opacity;
  final double stripeWidth;
  final double spacing;

  HazardPainter({
    required this.color,
    this.opacity = 0.08,
    this.stripeWidth = 12,
    this.spacing = 12,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: opacity)
      ..strokeWidth = stripeWidth
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (double i = -size.height; i < size.width; i += stripeWidth + spacing) {
      path.moveTo(i, 0);
      path.lineTo(i + size.height, size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant HazardPainter oldDelegate) => false;
}

class AdminOverrideScreen extends StatefulWidget {
  const AdminOverrideScreen({super.key});

  @override
  State<AdminOverrideScreen> createState() => _AdminOverrideScreenState();
}

class _AdminOverrideScreenState extends State<AdminOverrideScreen> {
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

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();

    return Scaffold(
      backgroundColor: AdminColors.pageBg(context),
      appBar: AppBar(
        title: const Text('Override Status'),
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
                    icon: Icons.tune_rounded,
                    title: 'No checkpoints yet',
                    subtitle: 'Add checkpoints from the admin hub first.',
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
                  itemBuilder: (context, index) => _OverrideCard(
                    checkpoint: filtered[index],
                    onStatusChanged: (id, direction, newStatus, oldStatus) {
                      _applyOverride(
                          context, id, direction, newStatus, oldStatus,
                          checkpointName: filtered[index].name);
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _applyOverride(
    BuildContext context,
    String id,
    String direction,
    CheckpointStatus newStatus,
    CheckpointStatus oldStatus, {
    required String checkpointName,
  }) async {
    final firestoreService = FirestoreService();

    // Optimistic update happens inside _OverrideCard via stream rebuild
    try {
      await firestoreService.updateStatus(
        checkpointId: id,
        direction: direction,
        status: newStatus,
      );

      if (!context.mounted) return;

      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '$checkpointName · $direction → ${newStatus.label}',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          duration: const Duration(seconds: 10),
          action: SnackBarAction(
            label: 'Undo',
            textColor: const Color(0xFF86EFAC),
            onPressed: () async {
              try {
                await firestoreService.updateStatus(
                  checkpointId: id,
                  direction: direction,
                  status: oldStatus,
                );
              } catch (_) {}
            },
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update: $e'),
          backgroundColor: AdminColors.red,
        ),
      );
    }
  }
}

// ── Override card ─────────────────────────────────────────────────────────────

class _OverrideCard extends StatefulWidget {
  final Checkpoint checkpoint;
  final void Function(
    String id,
    String direction,
    CheckpointStatus newStatus,
    CheckpointStatus oldStatus,
  ) onStatusChanged;

  const _OverrideCard({
    required this.checkpoint,
    required this.onStatusChanged,
  });

  @override
  State<_OverrideCard> createState() => _OverrideCardState();
}

class _OverrideCardState extends State<_OverrideCard> {
  bool _savingEntrance = false;
  bool _savingExit = false;

  // Determine card accent color based on worst status
  Color get _accentColor {
    final statuses = [
      widget.checkpoint.entranceStatus,
      widget.checkpoint.exitStatus,
    ];
    if (statuses.contains(CheckpointStatus.closed)) {
      return AdminColors.statusClosed;
    }
    if (statuses.contains(CheckpointStatus.crowded)) {
      return AdminColors.statusCrowded;
    }
    return AdminColors.statusOpen;
  }

  @override
  Widget build(BuildContext context) {
    final cp = widget.checkpoint;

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
      child: Stack(
        children: [
          // Background graphic representing "reality" / hazard
          if (_accentColor == AdminColors.statusClosed || _accentColor == AdminColors.statusCrowded)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CustomPaint(
                  painter: HazardPainter(
                    color: _accentColor,
                    opacity: _accentColor == AdminColors.statusClosed ? 0.08 : 0.04,
                  ),
                ),
              ),
            ),
          
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Colored left accent bar with glowing effect
                Container(
                  width: 6, 
                  decoration: BoxDecoration(
                    color: _accentColor,
                    boxShadow: [
                      BoxShadow(
                        color: _accentColor.withValues(alpha: 0.6),
                        blurRadius: 8,
                        spreadRadius: 1,
                      )
                    ]
                  ),
                ),

                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      // Header: name + coordinates
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cp.name,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AdminColors.textPrimary(context),
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    Icon(Icons.location_on_rounded,
                                        size: 12,
                                        color: AdminColors.textMuted(context)),
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        '${cp.latitude.toStringAsFixed(4)}°, '
                                        '${cp.longitude.toStringAsFixed(4)}°',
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
                        ],
                      ),

                      const SizedBox(height: 14),
                      const Divider(height: 1),
                      const SizedBox(height: 14),

                      // Entrance override
                      _DirectionOverrideRow(
                        label: 'Entrance',
                        icon: Icons.login_rounded,
                        current: cp.entranceStatus,
                        isSaving: _savingEntrance,
                        onChanged: (newStatus) async {
                          final old = cp.entranceStatus;
                          setState(() => _savingEntrance = true);
                          widget.onStatusChanged(
                              cp.id, 'entrance', newStatus, old);
                          await Future.delayed(const Duration(seconds: 1));
                          if (mounted) {
                            setState(() => _savingEntrance = false);
                          }
                        },
                      ),

                      const SizedBox(height: 12),

                      // Exit override
                      _DirectionOverrideRow(
                        label: 'Exit',
                        icon: Icons.logout_rounded,
                        current: cp.exitStatus,
                        isSaving: _savingExit,
                        onChanged: (newStatus) async {
                          final old = cp.exitStatus;
                          setState(() => _savingExit = true);
                          widget.onStatusChanged(
                              cp.id, 'exit', newStatus, old);
                          await Future.delayed(const Duration(seconds: 1));
                          if (mounted) {
                            setState(() => _savingExit = false);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ],
      ),
    );
  }
}

// ── Direction override row ────────────────────────────────────────────────────

class _DirectionOverrideRow extends StatelessWidget {
  final String label;
  final IconData icon;
  final CheckpointStatus current;
  final bool isSaving;
  final ValueChanged<CheckpointStatus> onChanged;

  const _DirectionOverrideRow({
    required this.label,
    required this.icon,
    required this.current,
    required this.isSaving,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label row
        Row(
          children: [
            Icon(icon, size: 14, color: AdminColors.textSecondary(context)),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AdminColors.textSecondary(context),
                letterSpacing: 0.2,
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(status: current, compact: true),
            const Spacer(),
            if (isSaving)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AdminColors.gradientMid,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        // Segmented pill selector
        _StatusSegmentedControl(
          current: current,
          onChanged: isSaving ? null : onChanged,
        ),
      ],
    );
  }
}

// ── Segmented control ─────────────────────────────────────────────────────────

class _StatusSegmentedControl extends StatelessWidget {
  final CheckpointStatus current;
  final ValueChanged<CheckpointStatus>? onChanged;

  const _StatusSegmentedControl({
    required this.current,
    required this.onChanged,
  });

  static const _options = [
    (status: CheckpointStatus.open, label: 'OPEN', color: Color(0xFF00E676)),
    (status: CheckpointStatus.crowded, label: 'CROWDED', color: Color(0xFFFFD600)),
    (status: CheckpointStatus.closed, label: 'CLOSED', color: Color(0xFFFF1744)),
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: _options.map((opt) {
        final isSelected = current == opt.status;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 6),
            child: GestureDetector(
              onTap: onChanged != null && !isSelected
                  ? () => onChanged!(opt.status)
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? opt.color.withValues(alpha: 0.15)
                      : AdminColors.pageBg(context).withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? opt.color.withValues(alpha: 0.8)
                        : AdminColors.border(context),
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected ? [
                    BoxShadow(
                      color: opt.color.withValues(alpha: 0.2),
                      blurRadius: 8,
                      spreadRadius: 1,
                    )
                  ] : null,
                ),
                child: Center(
                  child: Text(
                    opt.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: isSelected
                          ? FontWeight.w900
                          : FontWeight.w600,
                      color: isSelected
                          ? opt.color
                          : AdminColors.textMuted(context),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ── Shared empty / loading / error views ──────────────────────────────────────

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
              ),
            ),
          ],
        ),
      ),
    );
  }
}