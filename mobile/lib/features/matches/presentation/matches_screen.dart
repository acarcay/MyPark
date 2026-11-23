import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/l10n/language_toggle_pill.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_shell.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/legal_info_sheet.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../avatar_jersey/domain/avatar_jersey_models.dart';
import '../../map/data/courts_repository.dart';
import '../../teams/data/teams_repository.dart';
import '../../teams/domain/team_models.dart';
import 'widgets/baller_player_card.dart';
import 'widgets/match_chat_sheet.dart';
import 'widgets/vs_matchup_card.dart';

class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen> {
  List<SquadTeam> _myTeams = const [];
  int _selectedTeamIndex = 0;
  List<ScheduledMatchSummary> _upcomingMatches = const [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final repo = ref.read(teamsRepositoryProvider);
      final results = await Future.wait([
        repo.fetchMyTeams(),
        repo.fetchMyUpcomingMatches(),
      ]);

      if (mounted) {
        final teams = results[0] as List<SquadTeam>;
        setState(() {
          _myTeams = teams;
          if (_selectedTeamIndex >= teams.length) {
            _selectedTeamIndex = 0;
          }
          _upcomingMatches = results[1] as List<ScheduledMatchSummary>;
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

  Future<void> _openRecordScoreDialog(ScheduledMatchSummary match) async {
    final hostScoreCtrl = TextEditingController(text: '21');
    final guestScoreCtrl = TextEditingController(text: '15');

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'RECORD FINAL SCORE',
            style: Theme.of(ctx).textTheme.titleLarge,
          ),
          content: Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: hostScoreCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '${match.hostTeamTag} Score',
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text('VS'),
              ),
              Expanded(
                child: TextFormField(
                  controller: guestScoreCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: '${match.guestTeamTag ?? 'GUEST'} Score',
                  ),
                ),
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
              style: ElevatedButton.styleFrom(minimumSize: const Size(120, 40)),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('SAVE SCORE'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    final hScore = int.tryParse(hostScoreCtrl.text.trim()) ?? 21;
    final gScore = int.tryParse(guestScoreCtrl.text.trim()) ?? 15;

    try {
      await ref.read(courtsRepositoryProvider).completeMatch(
            matchId: match.id,
            hostScore: hScore,
            guestScore: gScore,
          );
      await _loadProfileData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Final score recorded! ELO ratings updated.'),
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

  Future<void> _confirmOpponentScore(ScheduledMatchSummary match) async {
    try {
      await ref.read(courtsRepositoryProvider).confirmMatchScore(match.id);
      await _loadProfileData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Score confirmed! ELO ratings updated.'),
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

  Future<void> _cancelMatch(ScheduledMatchSummary match) async {
    try {
      await ref.read(courtsRepositoryProvider).cancelMatch(match.id);
      await _loadProfileData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.surfaceElevated,
            content: Text('Match cancelled.'),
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

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(
          'DELETE ACCOUNT?',
          style: Theme.of(ctx)
              .textTheme
              .titleLarge
              ?.copyWith(color: AppColors.error),
        ),
        content: Text(
          'This will permanently delete your MyParkZone profile, avatar, and check-ins. This action cannot be undone.',
          style: Theme.of(ctx).textTheme.bodyMedium,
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
              backgroundColor: AppColors.error,
              minimumSize: const Size(120, 40),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('DELETE FOREVER'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await ref.read(authControllerProvider.notifier).deleteAccount();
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

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tabRefreshTickProvider, (_, __) {
      _loadProfileData();
    });

    final user = ref.watch(authControllerProvider).user;
    final s = ref.watch(stringsProvider);
    final textTheme = Theme.of(context).textTheme;

    final avatarConfig = AvatarConfig.fromJson(user?.avatarConfig);
    final activeTeam =
        _myTeams.isNotEmpty ? _myTeams[_selectedTeamIndex] : null;
    final activeJersey = activeTeam?.jerseyConfig ?? const JerseyConfig();

    int activeJerseyNumber = 23;
    if (activeTeam != null && user != null) {
      for (final m in activeTeam.members) {
        if (m.userId == user.id) {
          activeJerseyNumber = m.jerseyNumber;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(s.ballerProfileTitle),
        actions: [
          const Padding(
            padding: EdgeInsets.only(right: 6),
            child: Center(child: LanguageTogglePill()),
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout, color: AppColors.textSecondary),
            onPressed: () => ref.read(authControllerProvider.notifier).logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadProfileData,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            if (_myTeams.length > 1) ...[
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _myTeams.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (ctx, idx) {
                    final t = _myTeams[idx];
                    final selected = idx == _selectedTeamIndex;
                    return ChoiceChip(
                      label: Text('${t.name} [${t.tag}]'),
                      selected: selected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surfaceElevated,
                      onSelected: (_) =>
                          setState(() => _selectedTeamIndex = idx),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],

            // 2K-Style Holographic Baller Card
            BallerPlayerCard(
              username: user?.username ?? 'baller',
              position: user?.position ?? 'PG',
              heightCm: user?.heightCm ?? 185,
              jerseyNumber: activeJerseyNumber,
              squadName: activeTeam?.name,
              squadTag: activeTeam?.tag,
              eloRating: activeTeam?.eloRating ?? 1000,
              wins: activeTeam?.wins ?? 0,
              losses: activeTeam?.losses ?? 0,
              avatarConfig: avatarConfig,
              jerseyConfig: activeJersey,
              onEditAvatar: () async {
                await context.push('/avatar-editor');
                _loadProfileData();
              },
              onEditJersey: () async {
                await context.push('/team-designer');
                _loadProfileData();
              },
            ),

            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.myRunsTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  s.runsCount(_upcomingMatches.length),
                  style: textTheme.bodySmall?.copyWith(color: AppColors.secondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _error!,
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.error),
                  ),
                ),
              )
            else if (_upcomingMatches.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.event_busy_outlined,
                        color: AppColors.textSecondary,
                        size: 36,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.noScheduledYet,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._upcomingMatches.map((match) {
                final isCaptain = user != null &&
                    (match.hostCaptainId == user.id ||
                        match.guestCaptainId == user.id);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: VsMatchupCard(
                    match: match,
                    isCaptain: isCaptain,
                    currentUserId: user?.id,
                    formattedTime: _formatDateTime(match.scheduledAt),
                    onOpenChat: () {
                      showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: AppColors.surface,
                        builder: (_) => MatchChatSheet(
                          matchId: match.id,
                          title: '${match.hostTeamTag} • ${match.courtName}',
                        ),
                      );
                    },
                    onCancel: () => _cancelMatch(match),
                    onRecordScore: () => _openRecordScoreDialog(match),
                    onConfirmScore: () => _confirmOpponentScore(match),
                  ),
                );
              }),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: () => showLegalInfoSheet(
                    context,
                    type: LegalDocType.privacy,
                  ),
                  child: Text(
                    s.privacyPolicy,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Text('•', style: TextStyle(color: AppColors.textSecondary)),
                TextButton(
                  onPressed: () => showLegalInfoSheet(
                    context,
                    type: LegalDocType.terms,
                  ),
                  child: Text(
                    s.termsOfUse,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: _confirmDeleteAccount,
              icon: const Icon(
                Icons.delete_forever_outlined,
                color: AppColors.error,
                size: 18,
              ),
              label: Text(
                s.deleteAccount,
                style: const TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
