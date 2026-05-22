// lib/screens/admin_screen.dart
// Main admin hub with:
//  - Gradient hero banner (responsive: stacked on narrow screens)
//  - Live overview metric grid (2 cols on mobile, 4 on wide)
//  - Action grid navigating to sub-screens
//  - Staggered fade-in animation on metrics
//  - Access-denied guard

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checkpoint_model.dart';
import '../providers/app_provider.dart';
import '../themes/app_theme.dart';
import 'add_by_coordinates_screen.dart';
import 'add_by_map_tap_screen.dart';
import 'admin_override_screen.dart';
import 'manage_checkpoints_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    if (!provider.isAdmin) {
      return const _AccessDeniedView();
    }

    return Scaffold(
      backgroundColor: AdminColors.pageBg(context),
      appBar: AppBar(
        title: const Text('Admin Command Center'),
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
      body: StreamBuilder<List<Checkpoint>>(
        stream: provider.checkpointsStream,
        builder: (context, snapshot) {
          final checkpoints = snapshot.data ?? const <Checkpoint>[];
          final isLoading =
              snapshot.connectionState == ConnectionState.waiting;
          final hasError = snapshot.hasError;

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ── Hero banner ─────────────────────────────────────────────
              SliverToBoxAdapter(
                child: _AdminHero(
                  email: provider.currentUser?.email ?? 'Admin',
                  checkpoints: checkpoints,
                  isLoading: isLoading,
                ),
              ),

              // ── Error notice ─────────────────────────────────────────────
              if (hasError)
                SliverToBoxAdapter(
                  child: _InlineNotice(
                    icon: Icons.cloud_off_rounded,
                    text:
                        'Live checkpoint data is unavailable. Check your connection.',
                    color: AdminColors.red,
                  ),
                ),

              // ── Live overview section ─────────────────────────────────────
              SliverToBoxAdapter(
                child: _SectionLabel(
                  title: 'Live Overview',
                ),
              ),
              SliverToBoxAdapter(
                child: _OverviewGrid(
                  checkpoints: checkpoints,
                  isLoading: isLoading,
                ),
              ),

              // ── Control desk section ──────────────────────────────────────
              SliverToBoxAdapter(
                child: _SectionLabel(
                  title: 'Control Desk',
                  trailing: '4 tools',
                  trailingIcon: Icons.dashboard_customize_rounded,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: _ActionGrid(items: _buildActions(context)),
              ),
            ],
          );
        },
      ),
    );
  }

  List<_ActionConfig> _buildActions(BuildContext context) => [
        _ActionConfig(
          icon: Icons.add_location_alt_rounded,
          title: 'Coordinates',
          subtitle: 'Add a precise checkpoint via GPS',
          color: AdminColors.blue,
          onTap: () => Navigator.push(
            context,
            _slideRoute(const AddByCoordinatesScreen()),
          ),
        ),
        _ActionConfig(
          icon: Icons.touch_app_rounded,
          title: 'Map Tap',
          subtitle: 'Drop a checkpoint on the map',
          color: AdminColors.green,
          onTap: () => Navigator.push(
            context,
            _slideRoute(const AddByMapTapScreen()),
          ),
        ),
        _ActionConfig(
          icon: Icons.tune_rounded,
          title: 'Override',
          subtitle: 'Change live entrance & exit statuses',
          color: AdminColors.violet,
          onTap: () => Navigator.push(
            context,
            _slideRoute(const AdminOverrideScreen()),
          ),
        ),
        _ActionConfig(
          icon: Icons.inventory_2_rounded,
          title: 'Manage',
          subtitle: 'Review, inspect & delete records',
          color: AdminColors.orange,
          onTap: () => Navigator.push(
            context,
            _slideRoute(const ManageCheckpointsScreen()),
          ),
        ),
      ];

  static Route _slideRoute(Widget page) => PageRouteBuilder(
        pageBuilder: (context, a, animation) => page,
        transitionsBuilder: (context, anim, animation, child) => SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 320),
      );
}

// ── Access denied ─────────────────────────────────────────────────────────────

class _AccessDeniedView extends StatelessWidget {
  const _AccessDeniedView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminColors.pageBg(context),
      appBar: AppBar(
        title: const Text('Admin Panel'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AdminColors.heroGradient),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AdminColors.surface(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AdminColors.border(context)),
              boxShadow: [
                BoxShadow(
                  color: AdminColors.red.withValues(alpha: 0.08),
                  blurRadius: 32,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AdminColors.red.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    size: 36,
                    color: AdminColors.red,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Access Denied',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AdminColors.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'This area is reserved for checkpoint administrators only.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: AdminColors.textSecondary(context),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Radar Painter ─────────────────────────────────────────────────────────────

class RadarPainter extends CustomPainter {
  final double animationValue;
  final Color surfaceColor;

  RadarPainter(this.animationValue, this.surfaceColor);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width - 40, size.height / 2);
    final paint = Paint()
      ..color = surfaceColor.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final maxRadius = size.width;
    
    // Draw concentric circles
    for (int i = 1; i <= 4; i++) {
      final radius = (maxRadius / 4) * i;
      canvas.drawCircle(center, radius, paint);
    }
    
    // Radar sweep
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        center: Alignment.center,
        colors: [
          surfaceColor.withValues(alpha: 0.0),
          surfaceColor.withValues(alpha: 0.15),
          surfaceColor.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.1, 1.0],
        transform: GradientRotation(animationValue * 2 * math.pi),
      ).createShader(Rect.fromCircle(center: center, radius: maxRadius));
    
    // Draw sweeping cone
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: maxRadius),
      0,
      math.pi * 2,
      true,
      sweepPaint,
    );
  }

  @override
  bool shouldRepaint(covariant RadarPainter oldDelegate) => true;
}

// ── Hero banner ───────────────────────────────────────────────────────────────

class _AdminHero extends StatefulWidget {
  final String email;
  final List<Checkpoint> checkpoints;
  final bool isLoading;

  const _AdminHero({
    required this.email,
    required this.checkpoints,
    required this.isLoading,
  });

  @override
  State<_AdminHero> createState() => _AdminHeroState();
}

class _AdminHeroState extends State<_AdminHero> with SingleTickerProviderStateMixin {
  late AnimationController _radarAnim;

  @override
  void initState() {
    super.initState();
    _radarAnim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _radarAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final closedCount = widget.checkpoints
        .where((c) =>
            c.entranceStatus == CheckpointStatus.closed ||
            c.exitStatus == CheckpointStatus.closed)
        .length;
    final crowdedCount = widget.checkpoints
        .where((c) =>
            c.entranceStatus == CheckpointStatus.crowded ||
            c.exitStatus == CheckpointStatus.crowded)
        .length;

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AdminColors.heroGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AdminColors.gradientMid.withValues(alpha: 0.30),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _radarAnim,
                builder: (context, child) => CustomPaint(
                  painter: RadarPainter(_radarAnim.value, AdminColors.surface(context)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // On narrow screens (iPhone ≤ ~390pt) stack vertically
                  final isWide = constraints.maxWidth >= 560;

                  final titleWidget = _HeroTitle(email: widget.email, isLoading: widget.isLoading);
                  final snapshotWidget = _HeroSnapshot(
                    total: widget.checkpoints.length,
                    closed: closedCount,
                    crowded: crowdedCount,
                  );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: titleWidget),
                const SizedBox(width: 20),
                SizedBox(width: 260, child: snapshotWidget),
              ],
            );
          }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleWidget,
                    const SizedBox(height: 20),
                    snapshotWidget,
                  ],
                );
              },
            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroTitle extends StatelessWidget {
  final String email;
  final bool isLoading;

  const _HeroTitle({required this.email, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Session pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isLoading
                    ? Icons.sync_rounded
                    : Icons.verified_user_rounded,
                color: Colors.white,
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                isLoading ? 'Syncing Firestore' : 'Admin session active',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Checkpoint\nOperations',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -1,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.alternate_email_rounded,
                color: Colors.white54, size: 14),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                email,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroSnapshot extends StatelessWidget {
  final int total;
  final int closed;
  final int crowded;

  const _HeroSnapshot({
    required this.total,
    required this.closed,
    required this.crowded,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  label: 'Total',
                  value: total.toString(),
                  icon: Icons.route_rounded,
                ),
              ),
              Expanded(
                child: _HeroStat(
                  label: 'Closed',
                  value: closed.toString(),
                  icon: Icons.block_rounded,
                ),
              ),
              Expanded(
                child: _HeroStat(
                  label: 'Crowded',
                  value: crowded.toString(),
                  icon: Icons.groups_2_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Progress bar: % of checkpoints that are NOT closed
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  total == 0
                      ? 'No checkpoints'
                      : '${total - closed} of $total operational',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: LinearProgressIndicator(
                  minHeight: 6,
                  value: total == 0 ? 0 : (total - closed) / total,
                  backgroundColor: Colors.white.withValues(alpha: 0.18),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF86EFAC), // green-300
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _HeroStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String title;
  final String? trailing;
  final IconData? trailingIcon;

  const _SectionLabel({
    required this.title,
    this.trailing,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AdminColors.textPrimary(context),
                letterSpacing: -0.2,
              ),
            ),
          ),
          if (trailing != null && trailingIcon != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AdminColors.textSecondary(context).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: AdminColors.textSecondary(context).withValues(alpha: 0.25)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(trailingIcon, size: 13, color: AdminColors.textSecondary(context)),
                  const SizedBox(width: 5),
                  Text(
                    trailing!,
                    style: TextStyle(
                      color: AdminColors.textSecondary(context),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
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

// ── Overview grid ─────────────────────────────────────────────────────────────

class _OverviewGrid extends StatelessWidget {
  final List<Checkpoint> checkpoints;
  final bool isLoading;

  const _OverviewGrid({required this.checkpoints, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    final entrancesOpen = checkpoints
        .where((c) => c.entranceStatus == CheckpointStatus.open)
        .length;
    final exitsOpen = checkpoints
        .where((c) => c.exitStatus == CheckpointStatus.open)
        .length;
    final needsAttention = checkpoints
        .where((c) =>
            c.entranceStatus != CheckpointStatus.open ||
            c.exitStatus != CheckpointStatus.open)
        .length;

    final items = [
      _MetricData(
        icon: Icons.location_on_rounded,
        label: 'Checkpoints',
        value: isLoading ? '--' : checkpoints.length.toString(),
        color: AdminColors.blue,
      ),
      _MetricData(
        icon: Icons.login_rounded,
        label: 'Entrances Open',
        value: isLoading ? '--' : entrancesOpen.toString(),
        color: AdminColors.green,
      ),
      _MetricData(
        icon: Icons.logout_rounded,
        label: 'Exits Open',
        value: isLoading ? '--' : exitsOpen.toString(),
        color: AdminColors.teal,
      ),
      _MetricData(
        icon: Icons.priority_high_rounded,
        label: 'Need Attention',
        value: isLoading ? '--' : needsAttention.toString(),
        color: AdminColors.red,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cols = constraints.maxWidth >= 600 ? 4 : 2;
          final ratio = cols == 4 ? 1.6 : 1.15;
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: ratio,
            ),
            itemCount: items.length,
            itemBuilder: (context, i) => _AnimatedMetricTile(
              data: items[i],
              delay: Duration(milliseconds: 80 * i),
            ),
          );
        },
      ),
    );
  }
}

class _MetricData {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricData({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
}

class _AnimatedMetricTile extends StatefulWidget {
  final _MetricData data;
  final Duration delay;

  const _AnimatedMetricTile({required this.data, required this.delay});

  @override
  State<_AnimatedMetricTile> createState() => _AnimatedMetricTileState();
}

class _AnimatedMetricTileState extends State<_AnimatedMetricTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    Future.delayed(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: _MetricTile(data: widget.data),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final _MetricData data;

  const _MetricTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final bool isCritical = data.label == 'Need Attention' && data.value != '--' && data.value != '0';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCritical ? data.color.withValues(alpha: 0.04) : AdminColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCritical ? data.color.withValues(alpha: 0.6) : AdminColors.border(context),
          width: isCritical ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isCritical 
                ? data.color.withValues(alpha: 0.15) 
                : data.color.withValues(alpha: 0.06),
            blurRadius: isCritical ? 20 : 16,
            spreadRadius: isCritical ? 2 : 0,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(data.icon, color: data.color, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.value,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AdminColors.textPrimary(context),
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AdminColors.textSecondary(context),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Action grid ───────────────────────────────────────────────────────────────

class _ActionConfig {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ActionConfig({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
}

class _ActionGrid extends StatelessWidget {
  final List<_ActionConfig> items;

  const _ActionGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.crossAxisExtent >= 600 ? 4 : 2;
        return SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            // Taller tiles on mobile so subtitle text is comfortable
            childAspectRatio: cols == 4 ? 1.1 : 0.92,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, i) => _ActionTile(item: items[i]),
            childCount: items.length,
          ),
        );
      },
    );
  }
}

class _ActionTile extends StatefulWidget {
  final _ActionConfig item;

  const _ActionTile({required this.item});

  @override
  State<_ActionTile> createState() => _ActionTileState();
}

class _ActionTileState extends State<_ActionTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _pressController;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.96,
      upperBound: 1.0,
    )..value = 1.0;
    _scaleAnim = _pressController;
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: GestureDetector(
        onTapDown: (_) => _pressController.reverse(),
        onTapUp: (_) {
          _pressController.forward();
          widget.item.onTap();
        },
        onTapCancel: () => _pressController.forward(),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AdminColors.surface(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AdminColors.border(context)),
            boxShadow: [
              BoxShadow(
                color: widget.item.color.withValues(alpha: 0.07),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: widget.item.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(widget.item.icon,
                        color: widget.item.color, size: 22),
                  ),
                  const Spacer(),
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: widget.item.color.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      color: widget.item.color,
                      size: 16,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                widget.item.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AdminColors.textPrimary(context),
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.item.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AdminColors.textSecondary(context),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Inline notice ─────────────────────────────────────────────────────────────

class _InlineNotice extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _InlineNotice({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
