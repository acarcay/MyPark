import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/router/app_shell.dart';
import '../../../core/theme/app_theme.dart';
import '../../avatar_jersey/presentation/widgets/player_avatar_widget.dart';
import '../../avatar_jersey/presentation/widgets/team_logo_widget.dart';
import '../../matches/presentation/widgets/baller_player_card.dart';
import '../data/teams_repository.dart';
import '../domain/team_models.dart';

class TeamsScreen extends ConsumerStatefulWidget {
  const TeamsScreen({super.key});

  @override
  ConsumerState<TeamsScreen> createState() => _TeamsScreenState();
}

class _TeamsScreenState extends ConsumerState<TeamsScreen> {
  List<SquadTeam> _teams = const [];
  int _selectedTeamIndex = 0;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadTeams();
  }

  Future<void> _loadTeams() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final teams = await ref.read(teamsRepositoryProvider).fetchMyTeams();
      if (mounted) {
        setState(() {
          _teams = teams;
          if (_selectedTeamIndex >= teams.length) {
            _selectedTeamIndex = 0;
          }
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

  Future<void> _openJoinTeamDialog() async {
    final codeController = TextEditingController();
    final jerseyController = TextEditingController(text: '11');
    final formKey = GlobalKey<FormState>();

    final joined = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'JOIN SQUAD VIA INVITE CODE',
            style: Theme.of(ctx).textTheme.titleLarge,
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: codeController,
                  maxLength: 6,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: '6-Char Invite Code',
                    hintText: 'HRLM01',
                    counterText: '',
                    prefixIcon: Icon(Icons.vpn_key_outlined),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length != 6) {
                      return 'Enter a 6-character code';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: jerseyController,
                  maxLength: 2,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Desired Jersey Number',
                    hintText: '0–99',
                    counterText: '',
                    prefixIcon: Icon(Icons.numbers),
                  ),
                  validator: (val) {
                    final n = int.tryParse(val?.trim() ?? '');
                    if (n == null || n < 0 || n > 99) {
                      return 'Enter 0–99';
                    }
                    return null;
                  },
                ),
              ],
            ),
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
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await ref.read(teamsRepositoryProvider).joinTeamByCode(
                        inviteCode: codeController.text,
                        jerseyNumber: int.parse(jerseyController.text.trim()),
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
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
              child: const Text('JOIN SQUAD'),
            ),
          ],
        );
      },
    );

    if (joined == true) {
      await _loadTeams();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Welcome to the squad!'),
          ),
        );
      }
    }
  }

  Future<void> _copyInviteCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.secondary,
          content: Text(
            'Invite code "$code" copied to clipboard!',
            style: const TextStyle(
              color: AppColors.background,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }
  }

  Future<void> _openLeaderboardSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) {
        return FractionallySizedBox(
          heightFactor: 0.72,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(Icons.emoji_events, color: Color(0xFFFACC15), size: 26),
                    const SizedBox(width: 10),
                    Text(
                      'TOP SQUADS • STREET CRED',
                      style: Theme.of(ctx).textTheme.headlineMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: FutureBuilder<List<LeaderboardTeam>>(
                    future: ref.read(teamsRepositoryProvider).fetchLeaderboard(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: CircularProgressIndicator(color: AppColors.primary),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Text(
                            extractApiErrorMessage(snapshot.error!),
                            style: const TextStyle(color: AppColors.error),
                          ),
                        );
                      }
                      final teams = snapshot.data ?? const [];
                      if (teams.isEmpty) {
                        return const Center(
                          child: Text('No ranked squads yet.'),
                        );
                      }

                      return ListView.separated(
                        itemCount: teams.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final team = teams[index];
                          final rank = index + 1;
                          final rankColor = rank == 1
                              ? const Color(0xFFFACC15)
                              : rank == 2
                                  ? const Color(0xFFE5E7EB)
                                  : rank == 3
                                      ? const Color(0xFFD97706)
                                      : AppColors.textSecondary;

                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 30,
                                    child: Text(
                                      '#$rank',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(color: rankColor),
                                    ),
                                  ),
                                  TeamLogoWidget(
                                    logoConfig: team.logoConfig,
                                    size: 42,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${team.name} [${team.tag}]',
                                          style: Theme.of(context).textTheme.titleMedium,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${team.wins}W - ${team.losses}L • ${team.memberCount} players',
                                          style: Theme.of(context).textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.primary),
                                    ),
                                    child: Text(
                                      '${team.eloRating} ELO',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(tabRefreshTickProvider, (_, __) {
      _loadTeams();
    });
    final s = ref.watch(stringsProvider);
    final textTheme = Theme.of(context).textTheme;
    final activeTeam =
        _teams.isNotEmpty ? _teams[_selectedTeamIndex] : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.mySquadTitle),
        actions: [
          IconButton(
            tooltip: s.leaderboardTitle,
            icon: const Icon(Icons.emoji_events_outlined, color: Color(0xFFFACC15)),
            onPressed: _openLeaderboardSheet,
          ),
          TextButton.icon(
            onPressed: _openJoinTeamDialog,
            icon: const Icon(Icons.group_add_outlined, color: AppColors.secondary, size: 18),
            label: Text(
              s.joinCode,
              style: const TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Create New Squad',
            icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
            onPressed: () async {
              await context.push('/team-designer');
              _loadTeams();
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadTeams,
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _error!,
                            style: textTheme.bodyMedium?.copyWith(color: AppColors.error),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: _loadTeams,
                            child: const Text('RETRY'),
                          ),
                        ],
                      ),
                    ),
                  )
                : activeTeam == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Icon(
                                Icons.groups_2_outlined,
                                size: 64,
                                color: AppColors.primary,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                s.noSquadYet,
                                textAlign: TextAlign.center,
                                style: textTheme.headlineLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                s.noSquadSubtitle,
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  await context.push('/team-designer');
                                  _loadTeams();
                                },
                                icon: const Icon(Icons.checkroom),
                                label: Text(s.createSquadCta),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _openJoinTeamDialog,
                                icon: const Icon(Icons.vpn_key_outlined),
                                label: Text(s.joinViaCodeCta),
                              ),
                            ],
                          ),
                        ),
                      )
                    : CustomScrollView(
                        slivers: [
                          if (_teams.length > 1)
                            SliverToBoxAdapter(
                              child: SizedBox(
                                height: 50,
                                child: ListView.separated(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _teams.length,
                                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                                  itemBuilder: (ctx, idx) {
                                    final t = _teams[idx];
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
                            ),
                          // Team Banner Card (ELO Tier Glowing Frame)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                              child: Builder(
                                builder: (context) {
                                  final tier = StreetTier.fromElo(
                                    activeTeam.eloRating,
                                  );
                                  return Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          tier.color.withValues(alpha: 0.55),
                                          AppColors.border,
                                          AppColors.secondary
                                              .withValues(alpha: 0.35),
                                        ],
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(1.5),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(18),
                                        gradient: RadialGradient(
                                          center: const Alignment(-0.7, -0.6),
                                          radius: 1.2,
                                          colors: [
                                            tier.color.withValues(alpha: 0.16),
                                            AppColors.surface,
                                          ],
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        children: [
                                      Row(
                                        children: [
                                          TeamLogoWidget(
                                            logoConfig: activeTeam.logoConfig,
                                            size: 72,
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  activeTeam.name.toUpperCase(),
                                                  style: textTheme.headlineMedium,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  'TAG: [${activeTeam.tag}] • ${activeTeam.members.length} PLAYERS',
                                                  style: textTheme.bodySmall?.copyWith(
                                                    color: AppColors.secondary,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Wrap(
                                                  spacing: 8,
                                                  children: [
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: AppColors.primary.withValues(alpha: 0.16),
                                                        borderRadius: BorderRadius.circular(6),
                                                        border: Border.all(color: AppColors.primary),
                                                      ),
                                                      child: Text(
                                                        '${activeTeam.eloRating} ELO',
                                                        style: const TextStyle(
                                                          color: AppColors.primary,
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 3,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: AppColors.success.withValues(alpha: 0.14),
                                                        borderRadius: BorderRadius.circular(6),
                                                        border: Border.all(color: AppColors.success),
                                                      ),
                                                      child: Text(
                                                        '${activeTeam.wins}W - ${activeTeam.losses}L',
                                                        style: const TextStyle(
                                                          color: AppColors.success,
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    s.inviteCodeLabel,
                                                    style: textTheme.bodySmall,
                                                  ),
                                                  Text(
                                                    activeTeam.inviteCode,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: textTheme.titleLarge
                                                        ?.copyWith(
                                                      color: AppColors.secondary,
                                                      letterSpacing: 2.0,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            OutlinedButton.icon(
                                              style: OutlinedButton.styleFrom(
                                                minimumSize: const Size(0, 38),
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 8,
                                                ),
                                              ),
                                              onPressed: () => _copyInviteCode(
                                                activeTeam.inviteCode,
                                              ),
                                              icon: const Icon(Icons.copy, size: 16),
                                              label: Text(s.copyInviteCode),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                              child: Text(
                                s.squadRoster,
                                style: textTheme.titleLarge,
                              ),
                            ),
                          ),
                          // Visual Roster Grid
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            sliver: SliverGrid(
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                childAspectRatio: 0.72,
                              ),
                              delegate: SliverChildBuilderDelegate(
                                (context, idx) {
                                  final member = activeTeam.members[idx];
                                  final isCaptain = member.role == 'CAPTAIN';
                                  return Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          PlayerAvatarWidget(
                                            avatarConfig: member.avatarConfig,
                                            jerseyConfig: activeTeam.jerseyConfig,
                                            jerseyNumber:
                                                '${member.jerseyNumber}',
                                            teamTag: activeTeam.tag,
                                            size: 112,
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              if (isCaptain) ...[
                                                const Icon(
                                                  Icons.star,
                                                  color: AppColors.primary,
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 4),
                                              ],
                                              Flexible(
                                                child: Text(
                                                  member.username,
                                                  style: textTheme.titleMedium,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${member.position ?? 'PG'} • ${member.heightCm ?? 185} cm • #${member.jerseyNumber}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: textTheme.bodySmall?.copyWith(
                                              color: AppColors.secondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                                childCount: activeTeam.members.length,
                              ),
                            ),
                          ),
                        ],
                      ),
      ),
    );
  }
}
