import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../avatar_jersey/presentation/widgets/team_logo_widget.dart';
import '../../../teams/domain/team_models.dart';

class VsMatchupCard extends ConsumerWidget {
  final ScheduledMatchSummary match;
  final bool isCaptain;
  final String? currentUserId;
  final String formattedTime;
  final VoidCallback onOpenChat;
  final VoidCallback onCancel;
  final VoidCallback onRecordScore;
  final VoidCallback onConfirmScore;

  const VsMatchupCard({
    super.key,
    required this.match,
    required this.isCaptain,
    this.currentUserId,
    required this.formattedTime,
    required this.onOpenChat,
    required this.onCancel,
    required this.onRecordScore,
    required this.onConfirmScore,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final isOpen = match.status == 'OPEN';
    final isPending = match.status == 'PENDING_CONFIRMATION';
    final isCompleted = match.status == 'COMPLETED';
    final canConfirmScore = isPending &&
        isCaptain &&
        currentUserId != null &&
        match.scoreSubmittedById != currentUserId;

    final statusColor = isCompleted
        ? AppColors.success
        : isPending
            ? const Color(0xFFFACC15)
            : isOpen
                ? AppColors.primary
                : AppColors.secondary;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.surface,
        border: Border.all(
          color: statusColor.withValues(alpha: 0.45),
          width: 1.2,
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.surfaceElevated.withValues(alpha: 0.9),
            AppColors.surface,
          ],
        ),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          // Top Meta Strip: Court Name + Status Chip
          Row(
            children: [
              const Icon(Icons.location_on, size: 15, color: AppColors.secondary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  match.courtName.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.chakraPetch(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.secondary,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  '${match.formattedFormat} • ${match.status}',
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Face-Off VS Matchup Banner
          Row(
            children: [
              // Host Team
              Expanded(
                child: Column(
                  children: [
                    TeamLogoWidget(
                      logoConfig: match.hostTeamLogo,
                      size: 54,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      match.hostTeamTag,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.chakraPetch(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      match.hostTeamName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Center VS or Final Score Badge
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    if (isCompleted || isPending)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: (isCompleted
                                  ? AppColors.success
                                  : const Color(0xFFFACC15))
                              .withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isCompleted
                                ? AppColors.success
                                : const Color(0xFFFACC15),
                          ),
                        ),
                        child: Text(
                          '${match.hostScore ?? 0} - ${match.guestScore ?? 0}',
                          style: GoogleFonts.chakraPetch(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: isCompleted
                                ? AppColors.success
                                : const Color(0xFFFACC15),
                          ),
                        ),
                      )
                    else
                      Text(
                        'VS',
                        style: GoogleFonts.chakraPetch(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: AppColors.primary,
                          letterSpacing: 1.5,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      formattedTime,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (match.pickupPlayersCount > 0)
                      Text(
                        '+${match.pickupPlayersCount} solo',
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),

              // Guest Team or Challenger Slot
              Expanded(
                child: Column(
                  children: [
                    if (match.guestTeamLogo != null)
                      TeamLogoWidget(
                        logoConfig: match.guestTeamLogo!,
                        size: 54,
                      )
                    else
                      Container(
                        width: 54,
                        height: 54,
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.6),
                            width: 1.8,
                          ),
                        ),
                        child: const Icon(
                          Icons.question_mark_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      match.guestTeamTag ?? 'OPEN',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.chakraPetch(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: match.guestTeamTag != null
                            ? AppColors.textPrimary
                            : AppColors.primary,
                      ),
                    ),
                    Text(
                      match.guestTeamName ?? 'Challenger Wanted',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (!isCompleted) ...[
            const Divider(height: 20, color: AppColors.border),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                  ),
                  onPressed: onOpenChat,
                  icon: const Icon(Icons.forum_outlined, size: 15),
                  label: Text(s.lobbyChat, style: const TextStyle(fontSize: 12)),
                ),
                if (isCaptain) ...[
                  TextButton.icon(
                    onPressed: onCancel,
                    icon: const Icon(
                      Icons.cancel_outlined,
                      size: 16,
                      color: AppColors.error,
                    ),
                    label: Text(
                      s.cancel,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (canConfirmScore)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: AppColors.background,
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      onPressed: onConfirmScore,
                      icon: const Icon(Icons.verified_outlined, size: 15),
                      label: Text(
                        s.confirmScore,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    )
                  else if (isPending)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFACC15).withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFFACC15)),
                      ),
                      child: Text(
                        s.waitingOpponentConfirm,
                        style: const TextStyle(
                          color: Color(0xFFFACC15),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 34),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      onPressed: onRecordScore,
                      icon: const Icon(Icons.emoji_events, size: 15),
                      label: Text(
                        s.finishAndScore,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
