import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../models/checkpoint_model.dart';
import '../providers/app_provider.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../widgets/checkpoint_bottom_sheet.dart';
import '../widgets/map_legend.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const CameraPosition _initialCameraPosition = CameraPosition(
    target: LatLng(32.2211, 35.2544),
    zoom: 13.0,
  );

  final FirestoreService _firestoreService = FirestoreService();
  late final Stream<List<Checkpoint>> _checkpointStream;
  final Map<String, Checkpoint> _previousCheckpoints = {};

  GoogleMapController? _mapController;
  Set<Marker> _markers = <Marker>{};
  StreamSubscription<List<Checkpoint>>? _checkpointSubscription;
  bool _hasRequestedLocation = false;

  @override
  void initState() {
    super.initState();
    _checkpointStream = _firestoreService.getCheckpointsStream();
    _checkpointSubscription = _checkpointStream.listen(_handleCheckpointChanges);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestAndCenterLocation();
    });
  }

  @override
  void dispose() {
    _checkpointSubscription?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _requestAndCenterLocation() async {
    if (_hasRequestedLocation || !mounted) {
      return;
    }
    _hasRequestedLocation = true;

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return;
      await _showLocationDialog(
        'Location services are disabled. Please enable GPS to center the map on your position.',
      );
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      if (!mounted) return;
      await _showLocationDialog(
        'Location permission is permanently denied. The app needs location access to jump to your current position.',
        showSettings: true,
      );
      return;
    }

    if (permission == LocationPermission.denied) {
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    if (!mounted || _mapController == null) {
      return;
    }

    await _mapController!.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(position.latitude, position.longitude),
        14.0,
      ),
    );
  }

  Future<void> _showLocationDialog(
    String message, {
    bool showSettings = false,
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Location Access Needed'),
        content: Text(message),
        actions: [
          if (showSettings)
            TextButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await openAppSettings();
              },
              child: const Text('Open Settings'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _handleCheckpointChanges(List<Checkpoint> checkpoints) {
    final Map<String, Checkpoint> nextState = {
      for (final checkpoint in checkpoints) checkpoint.id: checkpoint,
    };

    final markers = checkpoints.map(_buildMarker).toSet();
    if (mounted) {
      setState(() {
        _markers = markers;
      });
    }

    if (_previousCheckpoints.isNotEmpty && mounted) {
      for (final checkpoint in checkpoints) {
        final previous = _previousCheckpoints[checkpoint.id];
        if (previous == null) continue;

        if (previous.entranceStatus != checkpoint.entranceStatus) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${checkpoint.name} — Entrance changed to ${checkpoint.entranceStatus.label}',
              ),
            ),
          );
        }

        if (previous.exitStatus != checkpoint.exitStatus) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${checkpoint.name} — Exit changed to ${checkpoint.exitStatus.label}',
              ),
            ),
          );
        }
      }
    }

    _previousCheckpoints
      ..clear()
      ..addAll(nextState);
  }

  Marker _buildMarker(Checkpoint checkpoint) {
    return Marker(
      markerId: MarkerId(checkpoint.id),
      position: LatLng(checkpoint.latitude, checkpoint.longitude),
      infoWindow: InfoWindow(title: checkpoint.name),
      icon: BitmapDescriptor.defaultMarkerWithHue(
        _markerHue(checkpoint),
      ),
      onTap: () => _openCheckpointSheet(checkpoint),
    );
  }

  double _markerHue(Checkpoint checkpoint) {
    if (checkpoint.entranceStatus == CheckpointStatus.closed ||
        checkpoint.exitStatus == CheckpointStatus.closed) {
      return BitmapDescriptor.hueRed;
    }

    if (checkpoint.entranceStatus == CheckpointStatus.crowded ||
        checkpoint.exitStatus == CheckpointStatus.crowded) {
      return BitmapDescriptor.hueYellow;
    }

    if (checkpoint.entranceStatus == CheckpointStatus.open &&
        checkpoint.exitStatus == CheckpointStatus.open) {
      return BitmapDescriptor.hueGreen;
    }

    return BitmapDescriptor.hueAzure;
  }

  void _openCheckpointSheet(Checkpoint checkpoint) {
    if (!mounted) return;
    showCheckpointBottomSheet(context, checkpoint);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkpoint Map'),
        actions: [
          if (provider.isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              tooltip: 'Admin Panel',
              onPressed: () => Navigator.pushNamed(context, '/admin'),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () async {
              await AuthService().signOut();
              if (!mounted) return;
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Checkpoint>>(
        stream: _checkpointStream,
        builder: (context, snapshot) {
          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: _initialCameraPosition,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                markers: _markers,
                onMapCreated: (controller) {
                  _mapController = controller;
                },
              ),
              const Positioned(
                left: 16,
                bottom: 16,
                child: SafeArea(child: MapLegend()),
              ),
            ],
          );
        },
      ),
    );
  }
}
