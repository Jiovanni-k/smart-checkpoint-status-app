// lib/screens/add_by_coordinates_screen.dart
// Redesigned to match the admin design system:
//  - Gradient AppBar
//  - Styled info banner
//  - Consistent form inputs (uses global InputDecorationTheme)
//  - Gradient submit button with loading state
//  - iPhone-safe safe-area padding

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../services/firestore_service.dart';
import '../providers/app_provider.dart';
import '../themes/app_theme.dart';

class AddByCoordinatesScreen extends StatefulWidget {
  const AddByCoordinatesScreen({super.key});

  @override
  State<AddByCoordinatesScreen> createState() =>
      _AddByCoordinatesScreenState();
}

class _AddByCoordinatesScreenState extends State<AddByCoordinatesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  bool _isSubmitting = false;

  final FirestoreService _firestoreService = FirestoreService();

  @override
  void dispose() {
    _nameController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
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
    return Scaffold(
      backgroundColor: AdminColors.pageBg(context),
      appBar: AppBar(
        title: const Text('Add via Coordinates'),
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
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info banner
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AdminColors.blue.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: AdminColors.blue.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AdminColors.blue.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.info_outline_rounded,
                            color: AdminColors.blue, size: 18),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Enter GPS coordinates for the new checkpoint.\n'
                          'Latitude: −90 to 90 · Longitude: −180 to 180',
                          style: TextStyle(
                            fontSize: 13,
                            color: AdminColors.blue,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Name
                _FieldLabel(label: 'Checkpoint Name'),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'e.g. Huwwara Checkpoint',
                    prefixIcon: Icon(Icons.label_outline_rounded,
                        color: AdminColors.textMuted(context), size: 20),
                  ),
                  maxLength: 50,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'Checkpoint name is required';
                    }
                    if (v.trim().length > 50) {
                      return 'Max 50 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Lat / Lng in a row on wide screens, stacked on narrow
                LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth >= 420) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _latField()),
                          const SizedBox(width: 16),
                          Expanded(child: _lngField()),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        _latField(),
                        const SizedBox(height: 16),
                        _lngField(),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 32),

                // Submit button
                _GradientButton(
                  label: _isSubmitting ? 'Adding…' : 'Add Checkpoint',
                  icon: _isSubmitting
                      ? null
                      : Icons.add_location_alt_rounded,
                  isLoading: _isSubmitting,
                  onPressed: _isSubmitting ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _latField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label: 'Latitude'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _latController,
          decoration: InputDecoration(
            hintText: 'e.g. 32.2211',
            prefixIcon: Icon(Icons.arrow_upward_rounded,
                color: AdminColors.textMuted(context), size: 20),
          ),
          keyboardType: const TextInputType.numberWithOptions(
              decimal: true, signed: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
          ],
          textInputAction: TextInputAction.next,
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Required';
            final parsed = double.tryParse(v.trim());
            if (parsed == null) return 'Invalid number';
            if (parsed < -90 || parsed > 90) return '−90 to 90';
            return null;
          },
        ),
      ],
    );
  }

  Widget _lngField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FieldLabel(label: 'Longitude'),
        const SizedBox(height: 6),
        TextFormField(
          controller: _lngController,
          decoration: InputDecoration(
            hintText: 'e.g. 35.2544',
            prefixIcon: Icon(Icons.arrow_forward_rounded,
                color: AdminColors.textMuted(context), size: 20),
          ),
          keyboardType: const TextInputType.numberWithOptions(
              decimal: true, signed: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
          ],
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          validator: (v) {
            if (v == null || v.trim().isEmpty) return 'Required';
            final parsed = double.tryParse(v.trim());
            if (parsed == null) return 'Invalid number';
            if (parsed < -180 || parsed > 180) return '−180 to 180';
            return null;
          },
        ),
      ],
    );
  }
}

// ── Reusable sub-widgets ──────────────────────────────────────────────────────

class _FieldLabel extends StatelessWidget {
  final String label;
  const _FieldLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: AdminColors.textSecondary(context),
        letterSpacing: 0.3,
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