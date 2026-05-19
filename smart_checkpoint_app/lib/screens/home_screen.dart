import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../models/checkpoint_model.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../providers/app_provider.dart';
import '../widgets/checkpoint_bottom_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Map<String, Checkpoint> _previousState = {};

  static const LatLng _nablus = LatLng(32.2211, 35.2544);

  @override
  void initState() {
    super.initState();
    _requestLocationAndMove();
  }

  Future<void> _requestLocationAndMove() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Location Required'),
            content: const Text(
              'This app needs location access to show your position on the map. '
              'Please enable it in your device settings.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    if (permission == LocationPermission.whileInUse ||
        permission == LocationPermission.always) {
      final pos = await Geolocator.getCurrentPosition();
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 14.0),
      );
    }
  }

  double _markerHue(Checkpoint cp) {
    if (cp.entranceStatus == 'Open' && cp.exitStatus == 'Open') {
      return BitmapDescriptor.hueGreen;
    } else if (cp.entranceStatus == 'Closed' || cp.exitStatus == 'Closed') {
      return BitmapDescriptor.hueRed;
    } else if (cp.entranceStatus == 'Crowded' || cp.exitStatus == 'Crowded') {
      return BitmapDescriptor.hueYellow;
    }
    return BitmapDescriptor.hueAzure;
  }

  void _onCheckpointsUpdate(List<Checkpoint> checkpoints) {
    if (_previousState.isNotEmpty) {
      for (final cp in checkpoints) {
        final prev = _previousState[cp.id];
        if (prev == null) continue;

        if (prev.entranceStatus != cp.entranceStatus) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${cp.name} — Entrance changed to ${cp.entranceStatus}'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
        if (prev.exitStatus != cp.exitStatus) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${cp.name} — Exit changed to ${cp.exitStatus}'),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }

    _previousState = {for (final cp in checkpoints) cp.id: cp};

    setState(() {
      _markers = checkpoints.map((cp) {
        return Marker(
          markerId: MarkerId(cp.id),
          position: LatLng(cp.latitude, cp.longitude),
          icon: BitmapDescriptor.defaultMarkerWithHue(_markerHue(cp)),
          infoWindow: InfoWindow(title: cp.name),
          onTap: () {
            showModalBottomSheet(
              context: context,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              ),
              builder: (_) => CheckpointBottomSheet(checkpoint: cp),
            );
          },
        );
      }).toSet();
    });
  }

  void _showAddCheckpointDialog(LatLng latLng) {
    final nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Checkpoint'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Location: ${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Checkpoint Name',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty) return;
              FirestoreService().addCheckpoint(
                name: nameController.text.trim(),
                latitude: latLng.latitude,
                longitude: latLng.longitude,
              );
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Checkpoint added ✅')),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AppProvider>().isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkpoint Map'),
        actions: [
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: 'Admin Panel',
              onPressed: () => Navigator.pushNamed(context, '/admin'),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await AuthService().signOut();
              if (mounted) Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Checkpoint>>(
        stream: FirestoreService().getCheckpointsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _onCheckpointsUpdate(snapshot.data!);
            });
          }

          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: const CameraPosition(
                  target: _nablus,
                  zoom: 13.0,
                ),
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                markers: _markers,
                onLongPress: isAdmin ? _showAddCheckpointDialog : null, // 👈 added
                onMapCreated: (controller) {
                  _mapController = controller;
                  _requestLocationAndMove();
                },
              ),
              Positioned(
                bottom: 100,
                left: 12,
                child: _MapLegend(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MapLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _LegendItem(color: Colors.green, label: 'All Open'),
          SizedBox(height: 6),
          _LegendItem(color: Colors.red, label: 'Has Closed'),
          SizedBox(height: 6),
          _LegendItem(color: Colors.amber, label: 'Has Crowded'),
          SizedBox(height: 6),
          _LegendItem(color: Colors.blue, label: 'Unknown'),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(radius: 7, backgroundColor: color),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}