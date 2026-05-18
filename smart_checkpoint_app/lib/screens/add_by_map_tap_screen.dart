// lib/screens/add_by_map_tap_screen.dart
// Allows an admin to add a checkpoint by long-pressing on a Google Map.
// The selected location is shown as a red marker. The admin then enters a name
// in the bottom panel and taps Save to write the checkpoint to Firestore.

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../services/firestore_service.dart';

class AddByMapTapScreen extends StatefulWidget {
  const AddByMapTapScreen({super.key});

  @override
  State<AddByMapTapScreen> createState() => _AddByMapTapScreenState();
}

class _AddByMapTapScreenState extends State<AddByMapTapScreen> {
  GoogleMapController? _mapController;

  // The location the admin long-pressed on — null until they select one
  LatLng? _selectedLocation;

  // The single marker showing the selected location
  Set<Marker> _markers = {};

  final _nameController = TextEditingController();
  final _nameFormKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  final FirestoreService _firestoreService = FirestoreService();

  // Default camera position: Nablus, West Bank
  static const CameraPosition _initialCamera = CameraPosition(
    target: LatLng(32.2211, 35.2544),
    zoom: 13.0,
  );

  @override
  void dispose() {
    _nameController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  /// Called when the user long-presses on the map.
  /// Updates the selected location and places a marker there.
  void _onLongPress(LatLng latLng) {
    setState(() {
      _selectedLocation = latLng;
      _markers = {
        Marker(
          markerId: const MarkerId('selected'),
          position: latLng,
          infoWindow: InfoWindow(
            title: 'Selected Location',
            snippet:
                '${latLng.latitude.toStringAsFixed(5)}, ${latLng.longitude.toStringAsFixed(5)}',
          ),
        ),
      };
    });

    // Animate camera to the selected spot so the user can see it clearly
    _mapController?.animateCamera(CameraUpdate.newLatLng(latLng));
  }

  /// Validates the name field and selected location, then writes to Firestore.
  Future<void> _save() async {
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please long-press on the map to select a location'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (!_nameFormKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      await _firestoreService.addCheckpoint(
        name: _nameController.text.trim(),
        latitude: _selectedLocation!.latitude,
        longitude: _selectedLocation!.longitude,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Checkpoint added successfully ✅')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Checkpoint by Map Tap')),
      body: Column(
        children: [
          // Instruction banner at top
          Container(
            width: double.infinity,
            color: Colors.blue.shade50,
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: const Row(
              children: [
                Icon(Icons.touch_app, color: Colors.blue, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Long-press anywhere on the map to drop a pin',
                    style: TextStyle(color: Colors.blue, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

          // Map takes up most of the screen
          Expanded(
            flex: 3,
            child: GoogleMap(
              initialCameraPosition: _initialCamera,
              markers: _markers,
              onMapCreated: (controller) => _mapController = controller,
              onLongPress: _onLongPress, // This is the key interaction
              myLocationButtonEnabled: false,
            ),
          ),

          // Bottom panel: shows selected coords + name field + save button
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _nameFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Show selected coordinates or a placeholder message
                    if (_selectedLocation != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: Colors.green.withOpacity(0.4)),
                        ),
                        child: Text(
                          '📍 Selected: '
                          '${_selectedLocation!.latitude.toStringAsFixed(5)}, '
                          '${_selectedLocation!.longitude.toStringAsFixed(5)}',
                          style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w500),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.grey.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'No location selected yet — long-press the map above',
                          style:
                              TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ),
                    const SizedBox(height: 12),

                    // Checkpoint name field
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Checkpoint Name *',
                        hintText: 'e.g. Huwwara North Gate',
                        prefixIcon: Icon(Icons.label_outline),
                      ),
                      maxLength: 50,
                      textCapitalization: TextCapitalization.words,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Checkpoint name is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // Save button
                    SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _save,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                            _isSubmitting ? 'Saving...' : 'Confirm & Save'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}