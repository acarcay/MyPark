import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../avatar_jersey/domain/avatar_jersey_models.dart';
import '../../../avatar_jersey/presentation/widgets/player_avatar_widget.dart';

class StreetTier {
  final String label;
  final Color color;
  final Color glowColor;

  const StreetTier({
    required this.label,
    required this.color,
    required this.glowColor,
  });

  static StreetTier fromElo(int elo) {
    if (elo >= 1250) {
      return const StreetTier(
        label: 'DIAMOND',
        color: Color(0xFF00E5FF),
        glowColor: Color(0xFF00E5FF),
      );
    }
    if (elo >= 1150) {
      return const StreetTier(
        label: 'GOLD',
        color: Color(0xFFFACC15),
        glowColor: Color(0xFFF59E0B),
      );
    }
    if (elo >= 1050) {
      return const StreetTier(
        label: 'SILVER',
        color: Color(0xFFE2E8F0),
        glowColor: Color(0xFF94A3B8),
      );
    }
    return const StreetTier(
      label: 'STREET',
      color: AppColors.primary,
      glowColor: AppColors.primary,
    );
  }
}

class BallerPlayerCard extends ConsumerWidget {
  final String username;
  final String position;
  final int heightCm;
  final int jerseyNumber;
  final String? squadName;
  final String? squadTag;
  final int eloRating;
  final int wins;
  final int losses;
  final AvatarConfig avatarConfig;
  final JerseyConfig jerseyConfig;
  final VoidCallback onEditAvatar;
  final VoidCallback onEditJersey;

  const BallerPlayerCard({
    super.key,
    required this.username,
    required this.position,
    required this.heightCm,
    required this.jerseyNumber,
    this.squadName,
    this.squadTag,
    required this.eloRating,
    required this.wins,
    required this.losses,
    required this.avatarConfig,
    required this.jerseyConfig,
    required this.onEditAvatar,
    required this.onEditJersey,
  });

  Widget _buildStatCell(String label, String value, Color accent) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.chakraPetch(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final tier = StreetTier.fromElo(eloRating);
    final totalGames = wins + losses;
    final winRate = totalGames > 0 ? ((wins / totalGames) * 100).round() : 0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tier.color.withValues(alpha: 0.65),
            AppColors.border,
            AppColors.primary.withValues(alpha: 0.45),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: tier.glowColor.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(1.8),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: RadialGradient(
            center: const Alignment(0, -0.35),
            radius: 1.05,
            colors: [
              tier.color.withValues(alpha: 0.20),
              AppColors.surface,
              AppColors.background,
            ],
          ),
        ),
        child: Stack(
          children: [
            // Giant subtle jersey number watermark in background
            Positioned(
              right: -12,
              top: 24,
              child: IgnorePointer(
                child: Text(
                  '#$jerseyNumber',
                  style: GoogleFonts.chakraPetch(
                    fontSize: 132,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.04),
                    height: 0.9,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  // Top Tier & Position Header Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: tier.color.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: tier.color),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.workspace_premium,
                                size: 14, color: tier.color),
                            const SizedBox(width: 5),
                            Text(
                              '${tier.label} TIER',
                              style: GoogleFonts.chakraPetch(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                                color: tier.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '$position  •  #$jerseyNumber',
                          style: GoogleFonts.chakraPetch(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Animated Player Avatar
                  PlayerAvatarWidget(
                    avatarConfig: avatarConfig,
                    jerseyConfig: jerseyConfig,
                    jerseyNumber: '$jerseyNumber',
                    teamTag: squadTag ?? position,
                    size: 190,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '@$username'.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          letterSpacing: 1.2,
                        ),
                  ),
                  if (squadName != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      squadName!.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: tier.color,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  // 4-Column 2K Stat Strip
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        _buildStatCell('ELO', '$eloRating', tier.color),
                        Container(width: 1, height: 26, color: AppColors.border),
                        _buildStatCell('W-L', '$wins-$losses', AppColors.success),
                        Container(width: 1, height: 26, color: AppColors.border),
                        _buildStatCell('WIN %', '$winRate%', AppColors.secondary),
                        Container(width: 1, height: 26, color: AppColors.border),
                        _buildStatCell('HEIGHT', '$heightCm', AppColors.textPrimary),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: onEditAvatar,
                          icon: const Icon(
                            Icons.face_retouching_natural,
                            size: 17,
                          ),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              s.editAvatar,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: onEditJersey,
                          icon: const Icon(Icons.checkroom, size: 17),
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              s.editJersey,
                              style: const TextStyle(fontSize: 13),
                            ),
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
      ),
    );
  }
}
