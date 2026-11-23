import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../avatar_jersey/presentation/widgets/player_avatar_widget.dart';
import '../../../avatar_jersey/presentation/widgets/team_logo_widget.dart';
import '../../../matches/presentation/widgets/create_match_bottom_sheet.dart';
import '../../../matches/presentation/widgets/match_chat_sheet.dart';
import '../../data/courts_repository.dart';
import '../../domain/court_models.dart';

class CourtBottomSheet extends ConsumerStatefulWidget {
  final CourtSummary courtSummary;
  final VoidCallback onMatchUpdated;

  const CourtBottomSheet({
    super.key,
    required this.courtSummary,
    required this.onMatchUpdated,
  });

  @override
  ConsumerState<CourtBottomSheet> createState() => _CourtBottomSheetState();
}

class _CourtBottomSheetState extends ConsumerState<CourtBottomSheet> {
  static const String _soloEntryValue = '__SOLO__';

  CourtDetail? _courtDetail;
  bool _isLoading = true;
  bool _isCheckingIn = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCourtDetail();
  }

  Future<void> _loadCourtDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final detail = await ref
          .read(courtsRepositoryProvider)
          .fetchCourtDetails(widget.courtSummary.id);
      if (mounted) {
        setState(() {
          _courtDetail = detail;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = extractApiErrorMessage(e);
          _isLoading = false;
        });
      }
    }
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$day/$month • $hour:$minute';
  }

  Future<List<Map<String, dynamic>>> _loadCaptainTeams() async {
    final userId = ref.read(authControllerProvider).user?.id;
    final allTeams = await ref.read(courtsRepositoryProvider).fetchMyTeams();
    if (userId == null) return const [];
    return allTeams.where((t) => t['captainId'] == userId).toList();
  }

  Future<void> _openCreateMatchBottomSheet() async {
    final scheduled = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => CreateMatchBottomSheet(
        courtId: widget.courtSummary.id,
        courtName: widget.courtSummary.name,
      ),
    );

    if (scheduled == true) {
      await _loadCourtDetail();
      widget.onMatchUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Match scheduled! Court markers updated.'),
          ),
        );
      }
    }
  }

  Future<void> _challengeMatch(CourtMatchItem match) async {
    try {
      final user = ref.read(authControllerProvider).user;
      final captainTeams = await _loadCaptainTeams();
      final eligibleTeams =
          captainTeams.where((t) => t['id'] != match.hostTeamId).toList();

      if (!mounted) return;

      String selectedGuestTeamId = eligibleTeams.isNotEmpty
          ? eligibleTeams.first['id'] as String
          : _soloEntryValue;

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (ctx, setDialogState) {
              return AlertDialog(
                backgroundColor: AppColors.surface,
                title: Text(
                  'CHALLENGE ${match.hostTeam.name.toUpperCase()}',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Format: ${match.formattedFormat} • ${_formatDateTime(match.scheduledAt)}',
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedGuestTeamId,
                      dropdownColor: AppColors.surfaceElevated,
                      decoration: const InputDecoration(
                        labelText: 'Challenging Squad / Solo',
                      ),
                      items: [
                        ...eligibleTeams.map(
                          (t) => DropdownMenuItem<String>(
                            value: t['id'] as String,
                            child: Text('${t['name']} [${t['tag']}]'),
                          ),
                        ),
                        DropdownMenuItem<String>(
                          value: _soloEntryValue,
                          child: Text(
                            'SOLO CHALLENGE (@${user?.username ?? 'baller'})',
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedGuestTeamId = val);
                        }
                      },
                    ),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text(
                      'CANCEL',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(120, 42),
                    ),
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: const Text('ACCEPT CHALLENGE'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (confirmed != true) return;

      await ref.read(courtsRepositoryProvider).acceptMatch(
            matchId: match.id,
            guestTeamId: selectedGuestTeamId == _soloEntryValue
                ? null
                : selectedGuestTeamId,
          );
      await _loadCourtDetail();
      widget.onMatchUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Challenge accepted! Match is now FULL.'),
          ),
        );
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
    }
  }

  Future<void> _joinSoloPickup(CourtMatchItem match) async {
    try {
      await ref.read(courtsRepositoryProvider).joinMatchSolo(match.id);
      await _loadCourtDetail();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Joined pickup run as solo player!'),
          ),
        );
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
    }
  }

  Future<void> _openDirections() async {
    final lat = widget.courtSummary.latitude;
    final lng = widget.courtSummary.longitude;
    final uri = Platform.isIOS
        ? Uri.parse('https://maps.apple.com/?daddr=$lat,$lng&dirflg=w')
        : Uri.parse(
            'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng',
          );

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Maps app could not be opened.'),
        ),
      );
    }
  }

  Future<void> _openConditionDialog() async {
    final s = ref.read(stringsProvider);
    bool hasLighting =
        _courtDetail?.hasLighting ?? widget.courtSummary.hasLighting;
    bool hasNets = _courtDetail?.hasNets ?? widget.courtSummary.hasNets;
    int surfaceQuality =
        _courtDetail?.surfaceQuality ?? widget.courtSummary.surfaceQuality;
    bool isSaving = false;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.surface,
              title: Text(
                s.reportCondition,
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: AppColors.secondary,
                    title: Text(
                      s.nightLightingQuestion,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    value: hasLighting,
                    onChanged: (v) => setDialogState(() => hasLighting = v),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    activeTrackColor: AppColors.success,
                    title: Text(
                      s.netsQuestion,
                      style: Theme.of(ctx).textTheme.bodyMedium,
                    ),
                    value: hasNets,
                    onChanged: (v) => setDialogState(() => hasNets = v),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${s.surfaceQualityLabel}: $surfaceQuality / 5',
                    style: Theme.of(ctx).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(5, (index) {
                      final score = index + 1;
                      final active = score <= surfaceQuality;
                      return IconButton(
                        onPressed: () =>
                            setDialogState(() => surfaceQuality = score),
                        icon: Icon(
                          active ? Icons.star_rounded : Icons.star_border_rounded,
                          color: active
                              ? const Color(0xFFFFC107)
                              : AppColors.textSecondary,
                          size: 28,
                        ),
                      );
                    }),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSaving ? null : () => Navigator.of(ctx).pop(false),
                  child: Text(
                    s.cancel,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(120, 42),
                  ),
                  onPressed: isSaving
                      ? null
                      : () async {
                          setDialogState(() => isSaving = true);
                          try {
                            await ref
                                .read(courtsRepositoryProvider)
                                .updateCourtConditions(
                                  courtId: widget.courtSummary.id,
                                  hasLighting: hasLighting,
                                  hasNets: hasNets,
                                  surfaceQuality: surfaceQuality,
                                );
                            if (ctx.mounted) {
                              Navigator.of(ctx).pop(true);
                            }
                          } catch (e) {
                            setDialogState(() => isSaving = false);
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(
                                  backgroundColor: AppColors.error,
                                  content: Text(extractApiErrorMessage(e)),
                                ),
                              );
                            }
                          }
                        },
                  child: Text(isSaving ? s.saving : s.saveCondition),
                ),
              ],
            );
          },
        );
      },
    );

    if (updated == true) {
      await _loadCourtDetail();
      widget.onMatchUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: Text(s.conditionUpdatedMsg),
          ),
        );
      }
    }
  }

  Future<void> _toggleCheckIn(bool currentlyCheckedIn) async {
    setState(() => _isCheckingIn = true);
    try {
      final repo = ref.read(courtsRepositoryProvider);
      if (currentlyCheckedIn) {
        await repo.checkOutFromCourt(widget.courtSummary.id);
      } else {
        await repo.checkInToCourt(widget.courtSummary.id);
      }
      await _loadCourtDetail();
      widget.onMatchUpdated();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: currentlyCheckedIn
                ? AppColors.surfaceElevated
                : AppColors.success,
            content: Text(
              currentlyCheckedIn
                  ? 'Checked out from ${widget.courtSummary.name}.'
                  : 'You are checked in at ${widget.courtSummary.name}!',
            ),
          ),
        );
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
        setState(() => _isCheckingIn = false);
      }
    }
  }

  Widget _buildMetaChip({
    required IconData icon,
    required String label,
    Color color = AppColors.secondary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final textTheme = Theme.of(context).textTheme;
    final currentUserId = ref.watch(authControllerProvider).user?.id;
    final summary = widget.courtSummary;
    final matches = _courtDetail?.matches ?? const [];
    final checkIns = _courtDetail?.activeCheckIns ?? const [];
    final isMeCheckedIn =
        currentUserId != null && checkIns.any((c) => c.userId == currentUserId);

    return FractionallySizedBox(
      heightFactor: 0.74,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    summary.name.toUpperCase(),
                    style: textTheme.headlineLarge,
                  ),
                ),
                if (summary.isVerified)
                  const Tooltip(
                    message: 'Verified Court',
                    child: Icon(
                      Icons.verified,
                      color: AppColors.secondary,
                      size: 22,
                    ),
                  ),
              ],
            ),
            if ((summary.description ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(summary.description!, style: textTheme.bodyMedium),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildMetaChip(
                  icon: Icons.layers_outlined,
                  label: summary.surfaceType,
                  color: AppColors.primary,
                ),
                _buildMetaChip(
                  icon: Icons.sports_basketball_outlined,
                  label: '${summary.hoopCount} ${s.hoops}',
                  color: AppColors.secondary,
                ),
                _buildMetaChip(
                  icon: Icons.near_me_outlined,
                  label: '${summary.distanceKm.toStringAsFixed(2)} KM',
                  color: AppColors.textPrimary,
                ),
                _buildMetaChip(
                  icon: Icons.sensors,
                  label: '${checkIns.length} ${s.ballersLive}',
                  color: AppColors.success,
                ),
                GestureDetector(
                  onTap: _openDirections,
                  child: _buildMetaChip(
                    icon: Icons.directions_outlined,
                    label: s.directions.toUpperCase(),
                    color: AppColors.secondary,
                  ),
                ),
                GestureDetector(
                  onTap: _openConditionDialog,
                  child: _buildMetaChip(
                    icon: (_courtDetail?.hasLighting ?? summary.hasLighting)
                        ? Icons.lightbulb_rounded
                        : Icons.lightbulb_outline_rounded,
                    label: (_courtDetail?.hasLighting ?? summary.hasLighting)
                        ? s.nightLights
                        : s.noLights,
                    color: (_courtDetail?.hasLighting ?? summary.hasLighting)
                        ? const Color(0xFFFFC107)
                        : AppColors.textSecondary,
                  ),
                ),
                GestureDetector(
                  onTap: _openConditionDialog,
                  child: _buildMetaChip(
                    icon: Icons.grid_on_rounded,
                    label: (_courtDetail?.hasNets ?? summary.hasNets)
                        ? s.netsOk
                        : s.noNets,
                    color: (_courtDetail?.hasNets ?? summary.hasNets)
                        ? AppColors.success
                        : AppColors.error,
                  ),
                ),
                GestureDetector(
                  onTap: _openConditionDialog,
                  child: _buildMetaChip(
                    icon: Icons.star_rounded,
                    label: s.surfaceScore(
                      _courtDetail?.surfaceQuality ?? summary.surfaceQuality,
                    ),
                    color: const Color(0xFFFFC107),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Live Court Check-In Bar & Avatar Strip
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isMeCheckedIn ? AppColors.success : AppColors.border,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: checkIns.isNotEmpty
                              ? AppColors.success
                              : AppColors.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${s.onCourtNow} (${checkIns.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleMedium?.copyWith(
                            fontSize: 13,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          backgroundColor: isMeCheckedIn
                              ? AppColors.surface
                              : AppColors.success,
                          foregroundColor: isMeCheckedIn
                              ? AppColors.textPrimary
                              : AppColors.background,
                        ),
                        onPressed: _isCheckingIn
                            ? null
                            : () => _toggleCheckIn(isMeCheckedIn),
                        icon: Icon(
                          isMeCheckedIn
                              ? Icons.logout_rounded
                              : Icons.how_to_reg_rounded,
                          size: 15,
                        ),
                        label: Text(
                          isMeCheckedIn ? s.checkOut : s.checkIn,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (checkIns.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 82,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: checkIns.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (ctx, idx) {
                          final baller = checkIns[idx];
                          return SizedBox(
                            width: 64,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                PlayerAvatarWidget(
                                  avatarConfig: baller.avatarConfig,
                                  jerseyNumber: '${idx + 1}',
                                  teamTag: baller.position ?? 'PG',
                                  size: 54,
                                  animate: false,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  baller.username,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall?.copyWith(
                                    fontSize: 11,
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'UPCOMING RUNS & MATCHES',
                    style: textTheme.titleLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${matches.length} SCHEDULED',
                  style:
                      textTheme.bodySmall?.copyWith(color: AppColors.secondary),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: AppColors.primary),
                    )
                  : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            style: textTheme.bodyMedium
                                ?.copyWith(color: AppColors.error),
                          ),
                        )
                      : matches.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.sports_basketball,
                                    size: 40,
                                    color: AppColors.textSecondary,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'No upcoming matches yet. Be the first squad to claim this court!',
                                    textAlign: TextAlign.center,
                                    style: textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            )
                          : ListView.separated(
                              itemCount: matches.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final match = matches[index];
                                final isOpen = match.status == 'OPEN';
                                final isCompleted = match.status == 'COMPLETED';

                                return Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      children: [
                                        Row(
                                          children: [
                                            TeamLogoWidget(
                                              logoConfig:
                                                  match.hostTeam.logoConfig,
                                              size: 46,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    children: [
                                                      Flexible(
                                                        child: Text(
                                                          '${match.hostTeam.name} [${match.hostTeam.tag}]',
                                                          style: textTheme
                                                              .titleMedium,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: AppColors
                                                              .primary
                                                              .withValues(
                                                                  alpha: 0.2),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(6),
                                                        ),
                                                        child: Text(
                                                          match.formattedFormat,
                                                          style:
                                                              const TextStyle(
                                                            color: AppColors
                                                                .primary,
                                                            fontSize: 11,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    '${_formatDateTime(match.scheduledAt)} • ${match.pickupPlayersCount} solo joined',
                                                    style: textTheme.bodySmall,
                                                  ),
                                                  const SizedBox(height: 4),
                                                  GestureDetector(
                                                    onTap: () {
                                                      showModalBottomSheet<void>(
                                                        context: context,
                                                        isScrollControlled: true,
                                                        backgroundColor: AppColors.surface,
                                                        builder: (_) => MatchChatSheet(
                                                          matchId: match.id,
                                                          title:
                                                              '${match.hostTeam.tag} • ${summary.name}',
                                                        ),
                                                      );
                                                    },
                                                    child: const Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons.forum_outlined,
                                                          size: 13,
                                                          color: AppColors.secondary,
                                                        ),
                                                        SizedBox(width: 4),
                                                        Text(
                                                          'Lobby Chat',
                                                          style: TextStyle(
                                                            color: AppColors.secondary,
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.w700,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            if (isCompleted)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.success
                                                      .withValues(alpha: 0.16),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: AppColors.success,
                                                  ),
                                                ),
                                                child: Text(
                                                  '${match.hostScore ?? 0} - ${match.guestScore ?? 0}',
                                                  style: const TextStyle(
                                                    color: AppColors.success,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                                ),
                                              )
                                            else if (isOpen)
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.end,
                                                children: [
                                                  ElevatedButton(
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      minimumSize:
                                                          const Size(0, 34),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 12,
                                                        vertical: 6,
                                                      ),
                                                      backgroundColor:
                                                          AppColors.primary,
                                                    ),
                                                    onPressed: () =>
                                                        _challengeMatch(match),
                                                    child: const Text(
                                                      'Challenge',
                                                      style: TextStyle(
                                                          fontSize: 11),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  TextButton.icon(
                                                    style: TextButton.styleFrom(
                                                      minimumSize:
                                                          const Size(0, 26),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                    ),
                                                    onPressed: () =>
                                                        _joinSoloPickup(match),
                                                    icon: const Icon(
                                                      Icons.person_add_alt_1,
                                                      size: 13,
                                                      color:
                                                          AppColors.secondary,
                                                    ),
                                                    label: const Text(
                                                      '+1 Solo Join',
                                                      style: TextStyle(
                                                        color:
                                                            AppColors.secondary,
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              )
                                            else
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 10,
                                                  vertical: 6,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.secondary
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: AppColors.secondary,
                                                  ),
                                                ),
                                                child: Text(
                                                  'VS ${match.guestTeam?.tag ?? match.guestTeam?.name ?? 'SQUAD'}',
                                                  style: const TextStyle(
                                                    color: AppColors.secondary,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: _openDirections,
                    icon: const Icon(Icons.directions, size: 18),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.directions.toUpperCase()),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onPressed: _openCreateMatchBottomSheet,
                    icon: const Icon(Icons.bolt, size: 18),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(s.scheduleMatchHere),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
