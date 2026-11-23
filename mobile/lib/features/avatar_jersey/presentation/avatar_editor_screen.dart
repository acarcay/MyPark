import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/avatar_jersey_repository.dart';
import '../domain/avatar_jersey_models.dart';
import 'widgets/player_avatar_widget.dart';

class AvatarEditorScreen extends ConsumerStatefulWidget {
  final bool showAppBar;

  const AvatarEditorScreen({
    super.key,
    this.showAppBar = true,
  });

  @override
  ConsumerState<AvatarEditorScreen> createState() => _AvatarEditorScreenState();
}

class _AvatarEditorScreenState extends ConsumerState<AvatarEditorScreen> {
  final _rng = math.Random();
  late AvatarConfig _avatarConfig;
  late String _selectedPosition;
  late double _heightCm;
  int _activeCategoryIndex = 0;
  bool _isSaving = false;

  static const List<({String label, IconData icon})> _categories = [
    (label: 'Skin', icon: Icons.palette_outlined),
    (label: 'Hair', icon: Icons.content_cut_outlined),
    (label: 'Beard', icon: Icons.face_retouching_natural),
    (label: 'Gear', icon: Icons.auto_awesome_outlined),
    (label: 'Stats', icon: Icons.straighten),
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    _avatarConfig = AvatarConfig.fromJson(user?.avatarConfig);
    _selectedPosition = user?.position ?? 'PG';
    _heightCm = (user?.heightCm ?? 185).toDouble().clamp(140.0, 230.0);
  }

  void _randomizeAvatar() {
    HapticFeedback.mediumImpact();
    setState(() {
      _avatarConfig = AvatarConfig(
        skinColor: AvatarPresets.skinColors[_rng.nextInt(AvatarPresets.skinColors.length)],
        hairStyle: AvatarPresets.hairStyles[_rng.nextInt(AvatarPresets.hairStyles.length)],
        hairColor: AvatarPresets.hairColors[_rng.nextInt(AvatarPresets.hairColors.length)],
        facialHair:
            AvatarPresets.facialHairStyles[_rng.nextInt(AvatarPresets.facialHairStyles.length)],
        eyewear: AvatarPresets.eyewearStyles[_rng.nextInt(AvatarPresets.eyewearStyles.length)],
        armSleeve:
            AvatarPresets.armSleeveStyles[_rng.nextInt(AvatarPresets.armSleeveStyles.length)],
        chain: AvatarPresets.chainStyles[_rng.nextInt(AvatarPresets.chainStyles.length)],
      );
    });
  }

  Future<void> _saveAvatar() async {
    HapticFeedback.lightImpact();
    setState(() => _isSaving = true);
    try {
      final updatedUser = await ref
          .read(avatarJerseyRepositoryProvider)
          .updateMyAvatarAndStats(
            avatarConfig: _avatarConfig,
            position: _selectedPosition,
            heightCm: _heightCm.round(),
          );
      ref.read(authControllerProvider.notifier).updateUser(updatedUser);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Player avatar & stats saved!'),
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
        setState(() => _isSaving = false);
      }
    }
  }

  Widget _buildColorRow({
    required List<String> colors,
    required String selectedHex,
    required ValueChanged<String> onSelect,
  }) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: colors.map((hex) {
        final isSelected = hex.toUpperCase() == selectedHex.toUpperCase();
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelect(hex);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: parseHexColor(hex),
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected ? AppColors.secondary : AppColors.border,
                width: isSelected ? 3 : 1.5,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.secondary.withValues(alpha: 0.45),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            child: isSelected
                ? const Icon(Icons.check, size: 18, color: Colors.white)
                : null,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildChoiceRow({
    required List<String> options,
    required String selectedValue,
    required ValueChanged<String> onSelect,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((option) {
        final isSelected = option == selectedValue;
        final label = option.replaceAll('_', ' ').toUpperCase();
        return ChoiceChip(
          label: Text(label),
          selected: isSelected,
          selectedColor: AppColors.primary,
          backgroundColor: AppColors.surfaceElevated,
          side: BorderSide(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
          labelStyle: TextStyle(
            color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
          onSelected: (_) {
            HapticFeedback.selectionClick();
            onSelect(option);
          },
        );
      }).toList(),
    );
  }

  Widget _buildActiveCategoryPanel(TextTheme textTheme) {
    switch (_activeCategoryIndex) {
      case 0: // Skin
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SKIN TONE', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            _buildColorRow(
              colors: AvatarPresets.skinColors,
              selectedHex: _avatarConfig.skinColor,
              onSelect: (hex) => setState(
                () => _avatarConfig = _avatarConfig.copyWith(skinColor: hex),
              ),
            ),
          ],
        );

      case 1: // Hair
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HAIR STYLE', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            _buildChoiceRow(
              options: AvatarPresets.hairStyles,
              selectedValue: _avatarConfig.hairStyle,
              onSelect: (style) => setState(
                () => _avatarConfig = _avatarConfig.copyWith(hairStyle: style),
              ),
            ),
            const SizedBox(height: 18),
            Text('HAIR COLOR', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            _buildColorRow(
              colors: AvatarPresets.hairColors,
              selectedHex: _avatarConfig.hairColor,
              onSelect: (hex) => setState(
                () => _avatarConfig = _avatarConfig.copyWith(hairColor: hex),
              ),
            ),
          ],
        );

      case 2: // Beard
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('FACIAL HAIR', style: textTheme.titleLarge),
            const SizedBox(height: 12),
            _buildChoiceRow(
              options: AvatarPresets.facialHairStyles,
              selectedValue: _avatarConfig.facialHair,
              onSelect: (facial) => setState(
                () => _avatarConfig = _avatarConfig.copyWith(facialHair: facial),
              ),
            ),
          ],
        );

      case 3: // Gear (Accessories)
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('EYEWEAR', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            _buildChoiceRow(
              options: AvatarPresets.eyewearStyles,
              selectedValue: _avatarConfig.eyewear,
              onSelect: (eye) => setState(
                () => _avatarConfig = _avatarConfig.copyWith(eyewear: eye),
              ),
            ),
            const SizedBox(height: 18),
            Text('ARM SLEEVE', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            _buildChoiceRow(
              options: AvatarPresets.armSleeveStyles,
              selectedValue: _avatarConfig.armSleeve,
              onSelect: (sleeve) => setState(
                () => _avatarConfig = _avatarConfig.copyWith(armSleeve: sleeve),
              ),
            ),
            const SizedBox(height: 18),
            Text('CHAIN / BLING', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            _buildChoiceRow(
              options: AvatarPresets.chainStyles,
              selectedValue: _avatarConfig.chain,
              onSelect: (chain) => setState(
                () => _avatarConfig = _avatarConfig.copyWith(chain: chain),
              ),
            ),
          ],
        );

      case 4: // Stats
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('COURT POSITION', style: textTheme.titleLarge),
            const SizedBox(height: 10),
            _buildChoiceRow(
              options: AvatarPresets.positions,
              selectedValue: _selectedPosition,
              onSelect: (pos) => setState(() => _selectedPosition = pos),
            ),
            const SizedBox(height: 22),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('HEIGHT', style: textTheme.titleLarge),
                Text(
                  '${_heightCm.round()} cm',
                  style: textTheme.titleLarge?.copyWith(color: AppColors.primary),
                ),
              ],
            ),
            Slider(
              value: _heightCm,
              min: 140,
              max: 230,
              divisions: 90,
              activeColor: AppColors.primary,
              inactiveColor: AppColors.surfaceElevated,
              onChanged: (val) => setState(() => _heightCm = val),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final categoryLabels = [
      s.catSkin,
      s.catHair,
      s.catBeard,
      s.catGear,
      s.catStats,
    ];
    final textTheme = Theme.of(context).textTheme;

    final content = Column(
      children: [
        // 1. Sticky Live Preview Stage
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.15),
              radius: 0.9,
              colors: [
                AppColors.primary.withValues(alpha: 0.22),
                AppColors.surface,
                AppColors.background,
              ],
            ),
            border: const Border(
              bottom: BorderSide(color: AppColors.border),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PlayerAvatarWidget(
                    avatarConfig: _avatarConfig,
                    jerseyNumber: '23',
                    teamTag: _selectedPosition,
                    size: 175,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.secondary.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      '$_selectedPosition  •  ${_heightCm.round()} CM',
                      style: textTheme.labelLarge?.copyWith(
                        fontSize: 12,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 0,
                right: 0,
                child: Tooltip(
                  message: 'Randomize Baller',
                  child: Material(
                    color: AppColors.surfaceElevated,
                    shape: const CircleBorder(
                      side: BorderSide(color: AppColors.border),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.casino_outlined,
                        color: AppColors.secondary,
                      ),
                      onPressed: _randomizeAvatar,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. Category Pill Tabs
        SizedBox(
          height: 54,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            scrollDirection: Axis.horizontal,
            itemCount: _categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, idx) {
              final cat = _categories[idx];
              final selected = idx == _activeCategoryIndex;
              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _activeCategoryIndex = idx);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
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
              );
            },
          ),
        ),

        // 3. Scrollable Controls for Active Category
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: _buildActiveCategoryPanel(textTheme),
          ),
        ),

        // 4. Pinned Save Bar
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveAvatar,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textPrimary,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isSaving ? s.saving : s.saveAvatarBtn),
            ),
          ),
        ),
      ],
    );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('AVATAR EDITOR')),
      body: content,
    );
  }
}
