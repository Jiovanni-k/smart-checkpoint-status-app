// lib/screens/add_by_map_tap_screen.dart
// Redesigned to match the admin design system:
//  - Gradient AppBar
//  - Styled instruction banner
//  - Map takes max available height responsively
//  - Bottom sheet panel with gradient submit button
//  - iPhone-safe SafeArea

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../providers/app_provider.dart';
import '../themes/app_theme.dart';

class AddByMapTapScreen extends StatefulWidget {
  const AddByMapTapScreen({super.key});

  @override
  State<AddByMapTapScreen> createState() => _AddByMapTapScreenState();
}

class _AddByMapTapScreenState extends State<AddByMapTapScreen> {
  GoogleMapController? _mapController;
  LatLng? _selectedLocation;
  Set<Marker> _markers = {};

  final _nameController = TextEditingController();
  final _nameFormKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  final FirestoreService _firestoreService = FirestoreService();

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
    _mapController?.animateCamera(CameraUpdate.newLatLng(latLng));
  }

  Future<void> _save() async {
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Long-press the map to pick a location first'),
          backgroundColor: AdminColors.amber,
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
          const SnackBar(content: Text('Checkpoint added ✅')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: AdminColors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Responsive: on iPhone, map gets ~55% of screen height
    final screenHeight = MediaQuery.of(context).size.height;
    final mapFlex = screenHeight < 700 ? 5 : 6;
    final panelFlex = 10 - mapFlex; // 4 or 5

    return Scaffold(
      backgroundColor: AdminColors.pageBg(context),
      appBar: AppBar(
        title: const Text('Add via Map Tap'),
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
          // ── Instruction banner ────────────────────────────────────────
          Container(
            width: double.infinity,
            color: AdminColors.blue.withValues(alpha: 0.06),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AdminColors.blue.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.touch_app_rounded,
                      color: AdminColors.blue, size: 16),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Long-press anywhere on the map to drop a pin',
                    style: TextStyle(
                      color: AdminColors.blue,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Map ───────────────────────────────────────────────────────
          Expanded(
            flex: mapFlex,
            child: GoogleMap(
              initialCameraPosition: _initialCamera,
              markers: _markers,
              onMapCreated: (controller) => _mapController = controller,
              onLongPress: _onLongPress,
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
            ),
          ),

          // ── Bottom panel ──────────────────────────────────────────────
          Expanded(
            flex: panelFlex,
            child: Container(
              color: AdminColors.pageBg(context),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Form(
                    key: _nameFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Coordinates display
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          child: _selectedLocation != null
                              ? _CoordDisplay(location: _selectedLocation!)
                              : const _NoLocationHint(),
                        ),
                        const SizedBox(height: 12),

                        // Name field
                        TextFormField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            labelText: 'Checkpoint Name',
                            hintText: 'e.g. Huwwara North Gate',
                            prefixIcon: Icon(Icons.label_outline_rounded,
                                color: AdminColors.textMuted(context), size: 20),
                          ),
                          maxLength: 50,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _save(),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'Checkpoint name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),

                        // Save button
                        _GradientButton(
                          label: _isSubmitting ? 'Saving…' : 'Confirm & Save',
                          icon: _isSubmitting ? null : Icons.save_rounded,
                          isLoading: _isSubmitting,
                          onPressed: _isSubmitting ? null : _save,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _CoordDisplay extends StatelessWidget {
  final LatLng location;
  const _CoordDisplay({required this.location});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('coord'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AdminColors.green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminColors.green.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          const Icon(Icons.location_on_rounded,
              color: AdminColors.green, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${location.latitude.toStringAsFixed(5)}°, '
              '${location.longitude.toStringAsFixed(5)}°',
              style: const TextStyle(
                color: AdminColors.green,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoLocationHint extends StatelessWidget {
  const _NoLocationHint();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('hint'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AdminColors.border(context).withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.touch_app_rounded,
              color: AdminColors.textMuted(context), size: 16),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'No location selected — long-press the map above',
              style: TextStyle(
                color: AdminColors.textMuted(context),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _GradientButton({
    required this.label,
    this.icon,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Material(
        borderRadius: BorderRadius.circular(14),
        color: Colors.transparent,
        child: Ink(
          decoration: BoxDecoration(
            gradient: onPressed == null
                ? const LinearGradient(
                    colors: [Color(0xFFCBD5E1), Color(0xFF94A3B8)])
                : AdminColors.heroGradient,
            borderRadius: BorderRadius.circular(14),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isLoading)
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AdminColors.surface(context),
                    ),
                  )
                else if (icon != null)
                  Icon(icon, color: AdminColors.surface(context), size: 20),
                const SizedBox(width: 10),
                Text(
                  label,
                  style: TextStyle(
                    color: AdminColors.surface(context),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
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