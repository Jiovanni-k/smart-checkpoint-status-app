import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/checkpoint_model.dart';
import '../providers/app_provider.dart';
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
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Admin Command Center'),
        actions: [
          IconButton(
            tooltip: 'Manage checkpoints',
            icon: const Icon(Icons.manage_search_outlined),
            onPressed:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ManageCheckpointsScreen(),
                  ),
                ),
          ),
        ],
      ),
      body: StreamBuilder<List<Checkpoint>>(
        stream: provider.checkpointsStream,
        builder: (context, snapshot) {
          final checkpoints = snapshot.data ?? const <Checkpoint>[];
          final isLoading = snapshot.connectionState == ConnectionState.waiting;
          final hasError = snapshot.hasError;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _AdminHeader(
                  email: provider.currentUser?.email ?? 'Admin',
                  checkpoints: checkpoints,
                  isLoading: isLoading,
                ),
              ),
              if (hasError)
                SliverToBoxAdapter(
                  child: _InlineNotice(
                    icon: Icons.cloud_off_outlined,
                    text: 'Live checkpoint data is unavailable right now.',
                    color: Colors.red.shade700,
                  ),
                ),
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Live Overview',
                  actionLabel: isLoading ? 'Syncing' : 'Live',
                  actionIcon: isLoading ? Icons.sync : Icons.bolt_outlined,
                ),
              ),
              SliverToBoxAdapter(
                child: _OverviewGrid(
                  checkpoints: checkpoints,
                  isLoading: isLoading,
                ),
              ),
              SliverToBoxAdapter(
                child: _SectionHeader(
                  title: 'Control Desk',
                  actionLabel: '${_actionItems(context).length} tools',
                  actionIcon: Icons.dashboard_customize_outlined,
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: _ActionGrid(items: _actionItems(context)),
              ),
            ],
          );
        },
      ),
    );
  }

  List<_AdminAction> _actionItems(BuildContext context) {
    return [
      _AdminAction(
        icon: Icons.add_location_alt_outlined,
        title: 'Coordinates',
        subtitle: 'Add a precise checkpoint',
        color: const Color(0xFF2563EB),
        onTap:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddByCoordinatesScreen()),
            ),
      ),
      _AdminAction(
        icon: Icons.touch_app_outlined,
        title: 'Map Tap',
        subtitle: 'Drop a checkpoint on map',
        color: const Color(0xFF059669),
        onTap:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AddByMapTapScreen()),
            ),
      ),
      _AdminAction(
        icon: Icons.tune_outlined,
        title: 'Override',
        subtitle: 'Change live statuses',
        color: const Color(0xFF7C3AED),
        onTap:
            () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdminOverrideScreen()),
            ),
      ),
      _AdminAction(
        icon: Icons.inventory_2_outlined,
        title: 'Manage',
        subtitle: 'Review and delete records',
        color: const Color(0xFFEA580C),
        onTap:
            () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ManageCheckpointsScreen(),
              ),
            ),
      ),
    ];
  }
}

class _AccessDeniedView extends StatelessWidget {
  const _AccessDeniedView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: const Text('Admin Panel')),
      body: Center(
        child: Container(
          width: 360,
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 24,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 56, color: Color(0xFFDC2626)),
              SizedBox(height: 16),
              Text(
                'Access Denied',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 8),
              Text(
                'This area is reserved for checkpoint administrators.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  final String email;
  final List<Checkpoint> checkpoints;
  final bool isLoading;

  const _AdminHeader({
    required this.email,
    required this.checkpoints,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    final closedCount =
        checkpoints
            .where(
              (checkpoint) =>
                  checkpoint.entranceStatus == CheckpointStatus.closed ||
                  checkpoint.exitStatus == CheckpointStatus.closed,
            )
            .length;
    final crowdedCount =
        checkpoints
            .where(
              (checkpoint) =>
                  checkpoint.entranceStatus == CheckpointStatus.crowded ||
                  checkpoint.exitStatus == CheckpointStatus.crowded,
            )
            .length;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF1D4ED8), Color(0xFF4338CA)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.22),
            blurRadius: 28,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 680;
          final title = _HeroTitle(email: email, isLoading: isLoading);
          final snapshot = _HeroSnapshot(
            total: checkpoints.length,
            closed: closedCount,
            crowded: crowdedCount,
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: 20),
                SizedBox(width: 300, child: snapshot),
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [title, const SizedBox(height: 20), snapshot],
          );
        },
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isLoading ? Icons.sync : Icons.verified_user_outlined,
                color: Colors.white,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                isLoading ? 'Synchronizing Firestore' : 'Admin session active',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Checkpoint Operations',
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            fontWeight: FontWeight.w900,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          email,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.82),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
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
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _HeroStat(
                  label: 'Total',
                  value: total.toString(),
                  icon: Icons.route_outlined,
                ),
              ),
              Expanded(
                child: _HeroStat(
                  label: 'Closed',
                  value: closed.toString(),
                  icon: Icons.block_outlined,
                ),
              ),
              Expanded(
                child: _HeroStat(
                  label: 'Crowded',
                  value: crowded.toString(),
                  icon: Icons.groups_2_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              minHeight: 7,
              value: total == 0 ? 0 : (total - closed) / total,
              backgroundColor: Colors.white.withValues(alpha: 0.18),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF86EFAC),
              ),
            ),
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
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.74),
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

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
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final IconData actionIcon;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.actionIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: Color(0xFF0F172A),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(actionIcon, size: 15, color: const Color(0xFF475569)),
                const SizedBox(width: 6),
                Text(
                  actionLabel,
                  style: const TextStyle(
                    color: Color(0xFF475569),
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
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

class _OverviewGrid extends StatelessWidget {
  final List<Checkpoint> checkpoints;
  final bool isLoading;

  const _OverviewGrid({required this.checkpoints, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    final entrancesOpen =
        checkpoints
            .where(
              (checkpoint) =>
                  checkpoint.entranceStatus == CheckpointStatus.open,
            )
            .length;
    final exitsOpen =
        checkpoints
            .where(
              (checkpoint) => checkpoint.exitStatus == CheckpointStatus.open,
            )
            .length;
    final needsAttention =
        checkpoints
            .where(
              (checkpoint) =>
                  checkpoint.entranceStatus != CheckpointStatus.open ||
                  checkpoint.exitStatus != CheckpointStatus.open,
            )
            .length;

    final items = [
      _MetricData(
        icon: Icons.location_on_outlined,
        label: 'Checkpoints',
        value: isLoading ? '--' : checkpoints.length.toString(),
        color: const Color(0xFF2563EB),
      ),
      _MetricData(
        icon: Icons.login_outlined,
        label: 'Entrances Open',
        value: isLoading ? '--' : entrancesOpen.toString(),
        color: const Color(0xFF059669),
      ),
      _MetricData(
        icon: Icons.logout_outlined,
        label: 'Exits Open',
        value: isLoading ? '--' : exitsOpen.toString(),
        color: const Color(0xFF0D9488),
      ),
      _MetricData(
        icon: Icons.priority_high_outlined,
        label: 'Attention',
        value: isLoading ? '--' : needsAttention.toString(),
        color: const Color(0xFFDC2626),
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 760 ? 4 : 2;
          return GridView.builder(
            itemCount: items.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: columns == 4 ? 1.55 : 1.35,
            ),
            itemBuilder: (context, index) => _MetricTile(data: items[index]),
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

class _MetricTile extends StatelessWidget {
  final _MetricData data;

  const _MetricTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(data.icon, color: data.color, size: 22),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.value,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF0F172A),
                  height: 1,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminAction {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _AdminAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
}

class _ActionGrid extends StatelessWidget {
  final List<_AdminAction> items;

  const _ActionGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.crossAxisExtent >= 760 ? 4 : 2;
        return SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: columns == 4 ? 1.1 : 0.98,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) => _ActionTile(item: items[index]),
            childCount: items.length,
          ),
        );
      },
    );
  }
}

class _ActionTile extends StatelessWidget {
  final _AdminAction item;

  const _ActionTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(8),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: item.onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: item.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(item.icon, color: item.color, size: 24),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: item.color,
                      size: 20,
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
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
