// lib/screens/admin_screen.dart
// The Admin Panel landing screen. Only accessible to users with isAdmin == true
// in their Firestore users document. Shows three navigation cards, each leading
// to a different admin sub-feature. Acts as the hub for all admin functionality.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import 'add_by_coordinates_screen.dart';
import 'add_by_map_tap_screen.dart';
import 'manage_checkpoints_screen.dart';
import 'admin_override_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    // Guard: if non-admin somehow reaches this screen, block them immediately
    if (!provider.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Admin Panel')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_outline, size: 64, color: Colors.red),
              SizedBox(height: 16),
              Text(
                'Access Denied',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 8),
              Text(
                'You do not have admin privileges.',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome banner showing the admin's email
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                'Welcome, ${provider.currentUser?.email ?? 'Admin'}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
            ),
            const SizedBox(height: 8),

            // Navigation card 1: Add by Coordinates
            _AdminNavCard(
              icon: Icons.pin_drop_outlined,
              title: 'Add Checkpoint by Coordinates',
              subtitle:
                  'Manually enter latitude and longitude to place a new checkpoint',
              color: Colors.blue,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AddByCoordinatesScreen()),
              ),
            ),

            // Navigation card 2: Add by Map Tap
            _AdminNavCard(
              icon: Icons.map_outlined,
              title: 'Add Checkpoint by Map Tap',
              subtitle:
                  'Long-press anywhere on the map to select a location for a new checkpoint',
              color: Colors.green,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AddByMapTapScreen()),
              ),
            ),

            // Navigation card 3: Manage Checkpoints (view, override, delete)
            _AdminNavCard(
              icon: Icons.settings_outlined,
              title: 'Manage Checkpoints',
              subtitle:
                  'View all checkpoints, override their statuses, or delete them',
              color: Colors.orange,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const ManageCheckpointsScreen()),
              ),
            ),
            // Navigation card 4: Override Status (quickly override entrance/exit without going through the full manage screen)
            _AdminNavCard(
  icon: Icons.tune_outlined,
  title: 'Override Status',
  subtitle: 'Instantly override entrance or exit status for any checkpoint',
  color: Colors.purple,
  onTap: () => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const AdminOverrideScreen()),
  ),
),
          ],
        ),
      ),
    );
  }
}

/// Reusable card widget for each admin navigation option.
/// Shows an icon, title, subtitle, and a colored left accent bar.
class _AdminNavCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _AdminNavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Colored icon circle
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              // Title and subtitle
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey[400]),
            ],
          ),
        ),
      ),
    );
  }
}