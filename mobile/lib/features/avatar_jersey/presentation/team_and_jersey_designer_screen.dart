import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../teams/data/teams_repository.dart';
import '../../teams/domain/team_models.dart';
import '../data/avatar_jersey_repository.dart';
import '../domain/avatar_jersey_models.dart';
import 'widgets/player_avatar_widget.dart';
import 'widgets/team_logo_widget.dart';

class TeamAndJerseyDesignerScreen extends ConsumerStatefulWidget {
  final bool showAppBar;

  const TeamAndJerseyDesignerScreen({
    super.key,
    this.showAppBar = true,
  });

  @override
  ConsumerState<TeamAndJerseyDesignerScreen> createState() =>
      _TeamAndJerseyDesignerScreenState();
}

class _TeamAndJerseyDesignerScreenState
    extends ConsumerState<TeamAndJerseyDesignerScreen> {
  final _rng = math.Random();
  final _formKey = GlobalKey<FormState>();
  final _teamNameController = TextEditingController();
  final _teamTagController = TextEditingController(text: 'HOOP');
  final _jerseyNumberController = TextEditingController(text: '23');

  List<SquadTeam> _captainTeams = const [];
  SquadTeam? _editingTeam; // null = Create New Team mode
  LogoConfig _logoConfig = const LogoConfig();
  JerseyConfig _jerseyConfig = const JerseyConfig();
  int _activeCategoryIndex = 1; // Default to Jersey tab when editing, Identity when creating
  bool _isSubmitting = false;

  static const List<({String label, IconData icon})> _categories = [
    (label: 'Identity', icon: Icons.badge_outlined),
    (label: 'Jersey', icon: Icons.checkroom_outlined),
    (label: 'Logo', icon: Icons.shield_outlined),
  ];

  @override
  void initState() {
    super.initState();
    _loadCaptainTeams();
  }

  Future<void> _loadCaptainTeams() async {
    try {
      final userId = ref.read(authControllerProvider).user?.id;
      final teams = await ref.read(teamsRepositoryProvider).fetchMyTeams();
      final captained = userId == null
          ? <SquadTeam>[]
          : teams.where((t) => t.captainId == userId).toList();

      if (mounted) {
        setState(() {
          _captainTeams = captained;
          if (captained.isNotEmpty) {
            _selectEditingTeam(captained.first);
          } else {
            _activeCategoryIndex = 0; // Start on Identity if creating first team
          }
        });
      }
    } catch (_) {}
  }

  void _selectEditingTeam(SquadTeam? team) {
    _editingTeam = team;
    if (team != null) {
      _teamNameController.text = team.name;
      _teamTagController.text = team.tag;
      _logoConfig = team.logoConfig;
      _jerseyConfig = team.jerseyConfig;
      if (_activeCategoryIndex == 0) {
        _activeCategoryIndex = 1;
      }
    } else {
      _teamNameController.clear();
      _teamTagController.text = 'HOOP';
      _activeCategoryIndex = 0;
    }
  }

  void _randomizeDesign() {
    HapticFeedback.mediumImpact();
    const palette = AvatarPresets.teamPalette;
    final p1 = palette[_rng.nextInt(palette.length)];
    var p2 = palette[_rng.nextInt(palette.length)];
    if (p2 == p1) {
      p2 = palette[(_rng.nextInt(palette.length - 1) + 1) % palette.length];
    }
    final accent = palette[_rng.nextInt(palette.length)];

    setState(() {
      _jerseyConfig = JerseyConfig(
        pattern: AvatarPresets.jerseyPatterns[
            _rng.nextInt(AvatarPresets.jerseyPatterns.length)],
        primaryColor: p1,
        secondaryColor: p2,
        accentColor: accent,
      );
      _logoConfig = LogoConfig(
        iconName:
            AvatarPresets.logoIcons[_rng.nextInt(AvatarPresets.logoIcons.length)],
        primaryColor: p1,
        secondaryColor: accent,
      );
    });
  }

  @override
  void dispose() {
    _teamNameController.dispose();
    _teamTagController.dispose();
    _jerseyNumberController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_editingTeam == null) {
      if (_teamNameController.text.trim().length < 2 ||
          _teamTagController.text.trim().length < 2) {
        setState(() => _activeCategoryIndex = 0);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Please enter a valid Team Name and 2–4 char Tag.'),
          ),
        );
        return;
      }
      if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
        return;
      }
    }

    HapticFeedback.lightImpact();
    setState(() => _isSubmitting = true);
    try {
      if (_editingTeam != null) {
        await ref.read(avatarJerseyRepositoryProvider).updateTeamDesign(
              teamId: _editingTeam!.id,
              logoConfig: _logoConfig,
              jerseyConfig: _jerseyConfig,
            );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.success,
              content: Text(
                'Updated "${_editingTeam!.name}" jersey & logo design!',
              ),
            ),
          );
        }
      } else {
        final jerseyNum =
            int.tryParse(_jerseyNumberController.text.trim()) ?? 23;
        final createdTeam =
            await ref.read(avatarJerseyRepositoryProvider).createTeam(
                  name: _teamNameController.text.trim(),
                  tag: _teamTagController.text.trim().toUpperCase(),
                  captainJerseyNumber: jerseyNum,
                  logoConfig: _logoConfig,
                  jerseyConfig: _jerseyConfig,
                );

        final inviteCode = createdTeam['inviteCode'] as String? ?? '';
        await _loadCaptainTeams();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.success,
              content: Text(
                'Team "${createdTeam['name']}" created! Invite Code: $inviteCode',
              ),
            ),
          );
        }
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

  Widget _buildColorPalette({
    required String selectedHex,
    required ValueChanged<String> onSelect,
  }) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: AvatarPresets.teamPalette.map((hex) {
        final isSelected = hex.toUpperCase() == selectedHex.toUpperCase();
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelect(hex);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: parseHexColor(hex),
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.secondary : AppColors.border,
                width: isSelected ? 3 : 1.5,
              ),
            ),
            child: isSelected
                ? Icon(
                    Icons.check,
                    size: 16,
                    color: hex == '#F5F7FA' || hex == '#FACC15'
                        ? Colors.black
                        : Colors.white,
                  )
                : null,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildActiveCategoryPanel(TextTheme textTheme) {
    switch (_activeCategoryIndex) {
      case 0: // Identity
        if (_editingTeam != null) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('EDITING SQUAD', style: textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(
                    '${_editingTeam!.name.toUpperCase()} [${_editingTeam!.tag}]',
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Switch to the Jersey or Logo tab to customize your squad colors and emblem, or tap "+ NEW SQUAD" above to create a new team.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          );
        }

        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('NEW TEAM IDENTITY', style: textTheme.titleLarge),
              const SizedBox(height: 12),
              TextFormField(
                controller: _teamNameController,
                decoration: const InputDecoration(
                  labelText: 'Team Name',
                  hintText: 'Blacktop Kings',
                  prefixIcon: Icon(Icons.shield_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().length < 2) {
                    return 'Enter a team name (min 2 chars)';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _teamTagController,
                      maxLength: 4,
                      textCapitalization: TextCapitalization.characters,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: '4-Char Tag',
                        counterText: '',
                        prefixIcon: Icon(Icons.tag),
                      ),
                      validator: (val) {
                        if (val == null ||
                            val.trim().length < 2 ||
                            val.trim().length > 4) {
                          return '2–4 chars';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _jerseyNumberController,
                      maxLength: 2,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Jersey #',
                        counterText: '',
                        prefixIcon: Icon(Icons.numbers),
                      ),
                      validator: (val) {
                        final n = int.tryParse(val?.trim() ?? '');
                        if (n == null || n < 0 || n > 99) {
                          return '0–99';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );

      case 1: // Jersey
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('JERSEY PATTERN', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AvatarPresets.jerseyPatterns.map((pattern) {
                final selected = _jerseyConfig.pattern == pattern;
                return ChoiceChip(
                  label: Text(pattern.replaceAll('_', ' ').toUpperCase()),
                  selected: selected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceElevated,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(
                      () => _jerseyConfig =
                          _jerseyConfig.copyWith(pattern: pattern),
                    );
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text('Primary Color', style: textTheme.bodyMedium),
            const SizedBox(height: 8),
            _buildColorPalette(
              selectedHex: _jerseyConfig.primaryColor,
              onSelect: (hex) => setState(
                () => _jerseyConfig =
                    _jerseyConfig.copyWith(primaryColor: hex),
              ),
            ),
            const SizedBox(height: 14),
            Text('Secondary / Pattern Color', style: textTheme.bodyMedium),
            const SizedBox(height: 8),
            _buildColorPalette(
              selectedHex: _jerseyConfig.secondaryColor,
              onSelect: (hex) => setState(
                () => _jerseyConfig =
                    _jerseyConfig.copyWith(secondaryColor: hex),
              ),
            ),
            const SizedBox(height: 14),
            Text('Collar & Trim Accent', style: textTheme.bodyMedium),
            const SizedBox(height: 8),
            _buildColorPalette(
              selectedHex: _jerseyConfig.accentColor,
              onSelect: (hex) => setState(
                () => _jerseyConfig = _jerseyConfig.copyWith(accentColor: hex),
              ),
            ),
          ],
        );

      case 2: // Logo
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('TEAM CREST EMBLEM', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: AvatarPresets.logoIcons.map((icon) {
                final selected = _logoConfig.iconName == icon;
                return ChoiceChip(
                  label: Text(icon.toUpperCase()),
                  selected: selected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceElevated,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(
                      () => _logoConfig = _logoConfig.copyWith(iconName: icon),
                    );
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            Text('Logo Primary Color', style: textTheme.bodyMedium),
            const SizedBox(height: 8),
            _buildColorPalette(
              selectedHex: _logoConfig.primaryColor,
              onSelect: (hex) => setState(
                () => _logoConfig = _logoConfig.copyWith(primaryColor: hex),
              ),
            ),
            const SizedBox(height: 14),
            Text('Logo Secondary Color', style: textTheme.bodyMedium),
            const SizedBox(height: 8),
            _buildColorPalette(
              selectedHex: _logoConfig.secondaryColor,
              onSelect: (hex) => setState(
                () => _logoConfig = _logoConfig.copyWith(secondaryColor: hex),
              ),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final categoryLabels = [s.catIdentity, s.catJersey, s.catLogo];
    final user = ref.watch(authControllerProvider).user;
    final avatarConfig = AvatarConfig.fromJson(user?.avatarConfig);
    final textTheme = Theme.of(context).textTheme;

    final content = Column(
      children: [
        // 1. Sticky Live Preview Stage
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.2),
              radius: 0.95,
              colors: [
                parseHexColor(_jerseyConfig.primaryColor)
                    .withValues(alpha: 0.24),
                AppColors.surface,
                AppColors.background,
              ],
            ),
            border: const Border(
              bottom: BorderSide(color: AppColors.border),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_captainTeams.isNotEmpty) ...[
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      ..._captainTeams.map((t) {
                        final selected = _editingTeam?.id == t.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            visualDensity: VisualDensity.compact,
                            label: Text('EDIT: ${t.tag}'),
                            selected: selected,
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.surfaceElevated,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _selectEditingTeam(t));
                            },
                          ),
                        );
                      }),
                      ChoiceChip(
                        visualDensity: VisualDensity.compact,
                        label: const Text('+ NEW SQUAD'),
                        selected: _editingTeam == null,
                        selectedColor: AppColors.secondary,
                        backgroundColor: AppColors.surfaceElevated,
                        labelStyle: TextStyle(
                          color: _editingTeam == null
                              ? AppColors.background
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w800,
                        ),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectEditingTeam(null));
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Stack(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Flexible(
                        flex: 3,
                        child: PlayerAvatarWidget(
                          avatarConfig: avatarConfig,
                          jerseyConfig: _jerseyConfig,
                          jerseyNumber:
                              _jerseyNumberController.text.trim().isEmpty
                                  ? '23'
                                  : _jerseyNumberController.text.trim(),
                          teamTag:
                              _editingTeam?.tag ?? _teamTagController.text.trim(),
                          size: 150,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        flex: 2,
                        child: Column(
                          children: [
                            TeamLogoWidget(
                              logoConfig: _logoConfig,
                              size: 78,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              (_editingTeam?.tag ??
                                      (_teamTagController.text.trim().isEmpty
                                          ? 'TAG'
                                          : _teamTagController.text.trim()))
                                  .toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.headlineMedium?.copyWith(
                                color: AppColors.secondary,
                              ),
                            ),
                            Text('TEAM CREST', style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Tooltip(
                      message: 'Randomize Kit & Logo',
                      child: Material(
                        color: AppColors.surfaceElevated,
                        shape: const CircleBorder(
                          side: BorderSide(color: AppColors.border),
                        ),
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.casino_outlined,
                            color: AppColors.secondary,
                            size: 20,
                          ),
                          onPressed: _randomizeDesign,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 2. Category Pill Tabs
        SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_categories.length, (idx) {
              final cat = _categories[idx];
              final selected = idx == _activeCategoryIndex;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
                child: GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _activeCategoryIndex = idx);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          cat.icon,
                          size: 16,
                          color: selected
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          categoryLabels[idx],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? AppColors.textPrimary
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),

        // 3. Scrollable Controls
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: _buildActiveCategoryPanel(textTheme),
          ),
        ),

        // 4. Pinned Action Bar
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: ElevatedButton.icon(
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
                  : const Icon(Icons.checkroom),
              label: Text(
                _isSubmitting
                    ? 'SAVING...'
                    : _editingTeam != null
                        ? 'UPDATE ${_editingTeam!.tag} JERSEY & LOGO'
                        : 'CREATE TEAM & SAVE JERSEY',
              ),
            ),
          ),
        ),
      ],
    );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('TEAM & JERSEY DESIGNER')),
      body: content,
    );
  }
}
