import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../widgets/checkpoint_bottom_sheet.dart';
import '../models/checkpoint_model.dart';
import '../services/firestore_service.dart';
import '../providers/app_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};
  Map<String, Checkpoint> _previousState = {};
  StreamSubscription<List<Checkpoint>>? _checkpointSub;

  static const LatLng _nablus = LatLng(32.2211, 35.2544);

  @override
  void initState() {
    super.initState();
    _checkpointSub = FirestoreService().checkpointsStream.listen(_onCheckpointsUpdate);
    // Location is requested in onMapCreated once the controller is ready.
  }

  @override
  void dispose() {
    _checkpointSub?.cancel();
    _mapController?.dispose();
    super.dispose();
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

    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return;
    }

    // Use last-known position first for an instant camera snap,
    // then get the accurate position and move again.
    final last = await Geolocator.getLastKnownPosition();
    if (last != null && _mapController != null) {
      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(last.latitude, last.longitude), 14.0),
      );
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(pos.latitude, pos.longitude), 14.0),
      );
    } catch (_) {
      // If accurate position fails, last-known position (above) is already shown.
    }
  }

  double _markerHue(Checkpoint cp) {
    if (cp.entranceStatus == CheckpointStatus.open &&
        cp.exitStatus == CheckpointStatus.open) {
      return BitmapDescriptor.hueGreen;
    } else if (cp.entranceStatus == CheckpointStatus.closed ||
        cp.exitStatus == CheckpointStatus.closed) {
      return BitmapDescriptor.hueRed;
    } else if (cp.entranceStatus == CheckpointStatus.crowded ||
        cp.exitStatus == CheckpointStatus.crowded) {
      return BitmapDescriptor.hueYellow;
    }
    return BitmapDescriptor.hueAzure;
  }

  void _onCheckpointsUpdate(List<Checkpoint> checkpoints) {
    if (!mounted) return;

    if (_previousState.isNotEmpty) {
      for (final cp in checkpoints) {
        final prev = _previousState[cp.id];
        if (prev == null) continue;

        if (prev.entranceStatus != cp.entranceStatus) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${cp.name} — Entrance changed to ${cp.entranceStatus.label}',
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
        if (prev.exitStatus != cp.exitStatus) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${cp.name} — Exit changed to ${cp.exitStatus.label}',
              ),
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
          onTap: () => showCheckpointBottomSheet(
            context,
            cp,
            isAdmin: context.read<AppProvider>().isAdmin,
          ),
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
    final provider = context.watch<AppProvider>();
    final isAdmin = provider.isAdmin;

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
            onPressed: () => provider.signOut(),
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: _nablus,
              zoom: 13.0,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: true,
            markers: _markers,
            onLongPress: isAdmin ? _showAddCheckpointDialog : null,
            onMapCreated: (controller) {
              _mapController = controller;
              _requestLocationAndMove();
            },
          ),
          const Positioned(
            bottom: 100,
            left: 12,
            child: _MapLegend(),
          ),
        ],
      ),
    );
  }
}

class _MapLegend extends StatelessWidget {
  const _MapLegend();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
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
