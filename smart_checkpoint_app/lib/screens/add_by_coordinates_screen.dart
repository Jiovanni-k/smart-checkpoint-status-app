// lib/screens/add_by_coordinates_screen.dart
// Allows an admin to add a new checkpoint by typing its GPS coordinates manually.
// Contains a validated Form with TextFormFields for name, latitude, and longitude.
// On successful submission, writes to Firestore and pops back to AdminScreen.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/firestore_service.dart';

class AddByCoordinatesScreen extends StatefulWidget {
  const AddByCoordinatesScreen({super.key});

  @override
  State<AddByCoordinatesScreen> createState() =>
      _AddByCoordinatesScreenState();
}

class _AddByCoordinatesScreenState extends State<AddByCoordinatesScreen> {
  // GlobalKey allows us to call validate() and save() on the form
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  bool _isSubmitting = false;

  final FirestoreService _firestoreService = FirestoreService();

  @override
  void dispose() {
    // Always dispose controllers to avoid memory leaks
    _nameController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  /// Validates the form, then writes the checkpoint to Firestore.
  /// Shows a loading state on the button during submission.
  Future<void> _submit() async {
    // validate() triggers all validators and returns false if any fail
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      await _firestoreService.addCheckpoint(
        name: _nameController.text.trim(),
        latitude: double.parse(_latController.text.trim()),
        longitude: double.parse(_lngController.text.trim()),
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
      appBar: AppBar(title: const Text('Add Checkpoint by Coordinates')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Info banner
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Enter the GPS coordinates for the new checkpoint. '
                        'Latitude: -90 to 90. Longitude: -180 to 180.',
                        style: TextStyle(fontSize: 13, color: Colors.blue),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Checkpoint Name field
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Checkpoint Name *',
                  hintText: 'e.g. Huwwara Checkpoint',
                  prefixIcon: Icon(Icons.label_outline),
                ),
                maxLength: 50,
                textCapitalization: TextCapitalization.words,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Checkpoint name is required';
                  }
                  if (value.trim().length > 50) {
                    return 'Name must be 50 characters or fewer';
                  }
                  return null; // null means valid
                },
              ),
              const SizedBox(height: 16),

              // Latitude field
              TextFormField(
                controller: _latController,
                decoration: const InputDecoration(
                  labelText: 'Latitude *',
                  hintText: 'e.g. 32.2211',
                  prefixIcon: Icon(Icons.south_america_outlined),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                inputFormatters: [
                  // Only allow digits, minus sign, and decimal point
                  FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
                ],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Latitude is required';
                  }
                  final parsed = double.tryParse(value.trim());
                  if (parsed == null) {
                    return 'Enter a valid number (e.g. 32.2211)';
                  }
                  if (parsed < -90 || parsed > 90) {
                    return 'Latitude must be between -90 and 90';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Longitude field
              TextFormField(
                controller: _lngController,
                decoration: const InputDecoration(
                  labelText: 'Longitude *',
                  hintText: 'e.g. 35.2544',
                  prefixIcon: Icon(Icons.linear_scale_outlined),
                ),
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true, signed: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
                ],
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Longitude is required';
                  }
                  final parsed = double.tryParse(value.trim());
                  if (parsed == null) {
                    return 'Enter a valid number (e.g. 35.2544)';
                  }
                  if (parsed < -180 || parsed > 180) {
                    return 'Longitude must be between -180 and 180';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Submit button — shows spinner while submitting
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.add_location_alt_outlined),
                  label: Text(
                      _isSubmitting ? 'Adding...' : 'Add Checkpoint'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}