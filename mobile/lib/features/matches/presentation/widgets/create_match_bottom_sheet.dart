import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../map/data/courts_repository.dart';

class CreateMatchBottomSheet extends ConsumerStatefulWidget {
  final String courtId;
  final String courtName;

  const CreateMatchBottomSheet({
    super.key,
    required this.courtId,
    required this.courtName,
  });

  @override
  ConsumerState<CreateMatchBottomSheet> createState() =>
      _CreateMatchBottomSheetState();
}

class _CreateMatchBottomSheetState
    extends ConsumerState<CreateMatchBottomSheet> {
  static const String _soloEntryValue = '__SOLO__';

  bool _isLoadingTeams = true;
  bool _isSubmitting = false;
  List<Map<String, dynamic>> _captainTeams = const [];
  String _selectedTeamId = _soloEntryValue;
  String _selectedFormat = 'THREE_V_THREE';
  DateTime _scheduledAt = DateTime.now().add(const Duration(hours: 2));

  static const List<Map<String, String>> _formats = [
    {'value': 'ONE_V_ONE', 'label': '1v1'},
    {'value': 'THREE_V_THREE', 'label': '3v3'},
    {'value': 'FIVE_V_FIVE', 'label': '5v5'},
  ];

  @override
  void initState() {
    super.initState();
    _loadCaptainTeams();
  }

  Future<void> _loadCaptainTeams() async {
    try {
      final userId = ref.read(authControllerProvider).user?.id;
      final teams = await ref.read(courtsRepositoryProvider).fetchMyTeams();
      final captained = userId == null
          ? <Map<String, dynamic>>[]
          : teams.where((t) => t['captainId'] == userId).toList();

      if (mounted) {
        setState(() {
          _captainTeams = captained;
          _selectedTeamId = captained.isNotEmpty
              ? captained.first['id'] as String
              : _soloEntryValue;
          _isLoadingTeams = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingTeams = false);
      }
    }
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month/${local.year} • $hour:$minute';
  }

  Future<void> _pickFutureDateTime() async {
    final now = DateTime.now();
    final initialDate = _scheduledAt.isAfter(now)
        ? _scheduledAt
        : now.add(const Duration(hours: 1));

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initialDate),
    );
    if (pickedTime == null || !mounted) return;

    final candidate = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (!candidate.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Please select a future date and time.'),
        ),
      );
      return;
    }

    setState(() => _scheduledAt = candidate);
  }

  Future<void> _submit() async {
    if (!_scheduledAt.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Scheduled time must be in the future.'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final hostTeamId =
          _selectedTeamId == _soloEntryValue ? null : _selectedTeamId;
      await ref.read(courtsRepositoryProvider).scheduleMatch(
            courtId: widget.courtId,
            hostTeamId: hostTeamId,
            format: _selectedFormat,
            scheduledAt: _scheduledAt,
          );
      if (mounted) {
        Navigator.of(context).pop<bool>(true);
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
    final user = ref.watch(authControllerProvider).user;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, 24 + bottomInset),
      child: _isLoadingTeams
          ? const SizedBox(
              height: 180,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'SCHEDULE RUN • ${widget.courtName.toUpperCase()}',
                        style: textTheme.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop<bool>(false),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedTeamId,
                  isExpanded: true,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(
                    labelText: 'Host Squad / Solo Entry',
                    prefixIcon: Icon(Icons.shield_outlined),
                  ),
                  items: [
                    ..._captainTeams.map(
                      (team) => DropdownMenuItem<String>(
                        value: team['id'] as String,
                        child: Text(
                          '${team['name']} [${team['tag']}]',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    DropdownMenuItem<String>(
                      value: _soloEntryValue,
                      child: Text(
                        'SOLO / PICKUP HOST (@${user?.username ?? 'baller'})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _selectedTeamId = val);
                    }
                  },
                ),
                if (_captainTeams.isEmpty) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).pop<bool>(false);
                        context.push('/team-designer');
                      },
                      icon: const Icon(
                        Icons.add_moderator,
                        size: 16,
                        color: AppColors.secondary,
                      ),
                      label: const Text(
                        'Or create a custom squad first',
                        style: TextStyle(color: AppColors.secondary, fontSize: 12),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Text('MATCH FORMAT', style: textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: _formats.map((fmt) {
                    final isSelected = _selectedFormat == fmt['value'];
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          label: Center(child: Text(fmt['label']!)),
                          selected: isSelected,
                          selectedColor: AppColors.primary,
                          backgroundColor: AppColors.surfaceElevated,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w800,
                          ),
                          onSelected: (_) => setState(
                            () => _selectedFormat = fmt['value']!,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),
                Text('DATE & TIME', style: textTheme.titleMedium),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _pickFutureDateTime,
                  icon: const Icon(Icons.calendar_today_outlined, size: 18),
                  label: Text(_formatDateTime(_scheduledAt)),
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
                      : const Icon(Icons.sports_basketball),
                  label: Text(
                    _isSubmitting ? 'SCHEDULING...' : 'LOCK IN MATCH',
                  ),
                ),
              ],
            ),
    );
  }
}
