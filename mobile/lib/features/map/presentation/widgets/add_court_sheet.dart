import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/courts_repository.dart';
import '../../domain/court_models.dart';

class AddCourtSheet extends ConsumerStatefulWidget {
  final double latitude;
  final double longitude;

  const AddCourtSheet({
    super.key,
    required this.latitude,
    required this.longitude,
  });

  @override
  ConsumerState<AddCourtSheet> createState() => _AddCourtSheetState();
}

class _AddCourtSheetState extends ConsumerState<AddCourtSheet> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _surfaceType = 'ASPHALT';
  int _hoopCount = 2;
  bool _isSubmitting = false;

  static const _surfaces = ['ASPHALT', 'CONCRETE', 'TARTAN', 'WOOD'];

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final created = await ref.read(courtsRepositoryProvider).createCourt(
            name: _nameController.text.trim(),
            description: _descriptionController.text.trim(),
            latitude: widget.latitude,
            longitude: widget.longitude,
            hoopCount: _hoopCount,
            surfaceType: _surfaceType,
          );
      if (mounted) {
        Navigator.of(context).pop<CourtSummary>(created);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(extractApiErrorMessage(e)),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('ADD NEW STREET COURT', style: textTheme.headlineMedium),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Text(
              'Pin Coordinates: ${widget.latitude.toStringAsFixed(5)}, ${widget.longitude.toStringAsFixed(5)}',
              style: textTheme.bodySmall?.copyWith(color: AppColors.secondary),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Court Name',
                hintText: 'e.g. Rucker Park North',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (val) {
                if (val == null || val.trim().length < 2) {
                  return 'Court name must be at least 2 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description (Optional)',
                hintText: 'Lighting, chain nets, peak hours...',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _surfaceType,
                    dropdownColor: AppColors.surfaceElevated,
                    decoration: const InputDecoration(labelText: 'Surface Type'),
                    items: _surfaces
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _surfaceType = val);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _hoopCount,
                    dropdownColor: AppColors.surfaceElevated,
                    decoration: const InputDecoration(labelText: 'Hoops Count'),
                    items: const [1, 2, 4, 6, 8]
                        .map((c) => DropdownMenuItem(value: c, child: Text('$c Hoops')))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _hoopCount = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: _isSubmitting ? null : _submit,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textPrimary,
                      ),
                    )
                  : const Icon(Icons.add_location_alt),
              label: Text(_isSubmitting ? 'SUBMITTING...' : 'SUBMIT COURT'),
            ),
          ],
        ),
      ),
    );
  }
}
