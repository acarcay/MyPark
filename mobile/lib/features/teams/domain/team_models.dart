import '../../avatar_jersey/domain/avatar_jersey_models.dart';

class TeamMemberItem {
  final String id;
  final String userId;
  final int jerseyNumber;
  final String role; // CAPTAIN | MEMBER
  final String username;
  final String? position;
  final int? heightCm;
  final AvatarConfig avatarConfig;

  const TeamMemberItem({
    required this.id,
    required this.userId,
    required this.jerseyNumber,
    required this.role,
    required this.username,
    this.position,
    this.heightCm,
    required this.avatarConfig,
  });

  factory TeamMemberItem.fromJson(Map<String, dynamic> json) {
    final user = (json['user'] as Map<String, dynamic>?) ?? const {};
    return TeamMemberItem(
      id: json['id'] as String,
      userId: json['userId'] as String,
      jerseyNumber: (json['jerseyNumber'] as num?)?.toInt() ?? 0,
      role: (json['role'] as String?) ?? 'MEMBER',
      username: (user['username'] as String?) ?? 'Baller',
      position: user['position'] as String?,
      heightCm: (user['heightCm'] as num?)?.toInt(),
      avatarConfig: AvatarConfig.fromJson(
        user['avatarConfig'] as Map<String, dynamic>?,
      ),
    );
  }
}

class SquadTeam {
  final String id;
  final String name;
  final String tag;
  final String inviteCode;
  final String captainId;
  final int eloRating;
  final int wins;
  final int losses;
  final LogoConfig logoConfig;
  final JerseyConfig jerseyConfig;
  final List<TeamMemberItem> members;

  const SquadTeam({
    required this.id,
    required this.name,
    required this.tag,
    required this.inviteCode,
    required this.captainId,
    this.eloRating = 1000,
    this.wins = 0,
    this.losses = 0,
    required this.logoConfig,
    required this.jerseyConfig,
    required this.members,
  });

  factory SquadTeam.fromJson(Map<String, dynamic> json) {
    final rawMembers = (json['members'] as List<dynamic>?) ?? const [];
    return SquadTeam(
      id: json['id'] as String,
      name: json['name'] as String,
      tag: json['tag'] as String,
      inviteCode: (json['inviteCode'] as String?) ?? '',
      captainId: json['captainId'] as String,
      eloRating: (json['eloRating'] as num?)?.toInt() ?? 1000,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      logoConfig: LogoConfig.fromJson(
        json['logoConfig'] as Map<String, dynamic>?,
      ),
      jerseyConfig: JerseyConfig.fromJson(
        json['jerseyConfig'] as Map<String, dynamic>?,
      ),
      members: rawMembers
          .map((m) => TeamMemberItem.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LeaderboardTeam {
  final String id;
  final String name;
  final String tag;
  final int eloRating;
  final int wins;
  final int losses;
  final int memberCount;
  final LogoConfig logoConfig;

  const LeaderboardTeam({
    required this.id,
    required this.name,
    required this.tag,
    required this.eloRating,
    required this.wins,
    required this.losses,
    required this.memberCount,
    required this.logoConfig,
  });

  factory LeaderboardTeam.fromJson(Map<String, dynamic> json) {
    final countMap = json['_count'] as Map<String, dynamic>?;
    return LeaderboardTeam(
      id: json['id'] as String,
      name: json['name'] as String,
      tag: json['tag'] as String,
      eloRating: (json['eloRating'] as num?)?.toInt() ?? 1000,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      memberCount: (countMap?['members'] as num?)?.toInt() ?? 1,
      logoConfig: LogoConfig.fromJson(
        json['logoConfig'] as Map<String, dynamic>?,
      ),
    );
  }
}

class ScheduledMatchSummary {
  final String id;
  final String courtId;
  final String courtName;
  final String format;
  final DateTime scheduledAt;
  final String status; // OPEN | FULL | COMPLETED | CANCELLED
  final int? hostScore;
  final int? guestScore;
  final String? scoreSubmittedById;
  final String hostTeamName;
  final String hostTeamTag;
  final String? hostCaptainId;
  final LogoConfig hostTeamLogo;
  final String? guestTeamName;
  final String? guestTeamTag;
  final String? guestCaptainId;
  final LogoConfig? guestTeamLogo;
  final int pickupPlayersCount;

  const ScheduledMatchSummary({
    required this.id,
    required this.courtId,
    required this.courtName,
    required this.format,
    required this.scheduledAt,
    required this.status,
    this.hostScore,
    this.guestScore,
    this.scoreSubmittedById,
    required this.hostTeamName,
    required this.hostTeamTag,
    this.hostCaptainId,
    required this.hostTeamLogo,
    this.guestTeamName,
    this.guestTeamTag,
    this.guestCaptainId,
    this.guestTeamLogo,
    this.pickupPlayersCount = 0,
  });

  String get formattedFormat {
    switch (format) {
      case 'ONE_V_ONE':
        return '1v1';
      case 'THREE_V_THREE':
        return '3v3';
      case 'FIVE_V_FIVE':
      default:
        return '5v5';
    }
  }

  factory ScheduledMatchSummary.fromJson(Map<String, dynamic> json) {
    final court = (json['court'] as Map<String, dynamic>?) ?? const {};
    final host = (json['hostTeam'] as Map<String, dynamic>?) ?? const {};
    final guest = json['guestTeam'] as Map<String, dynamic>?;
    final pickupList = json['pickupPlayers'] as List<dynamic>?;

    return ScheduledMatchSummary(
      id: json['id'] as String,
      courtId: json['courtId'] as String,
      courtName: (court['name'] as String?) ?? 'Street Court',
      format: (json['format'] as String?) ?? 'THREE_V_THREE',
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      status: (json['status'] as String?) ?? 'OPEN',
      hostScore: (json['hostScore'] as num?)?.toInt(),
      guestScore: (json['guestScore'] as num?)?.toInt(),
      scoreSubmittedById: json['scoreSubmittedById'] as String?,
      hostTeamName: (host['name'] as String?) ?? 'Host Squad',
      hostTeamTag: (host['tag'] as String?) ?? 'HOST',
      hostCaptainId: host['captainId'] as String?,
      hostTeamLogo: LogoConfig.fromJson(
        host['logoConfig'] as Map<String, dynamic>?,
      ),
      guestTeamName: guest?['name'] as String?,
      guestTeamTag: guest?['tag'] as String?,
      guestCaptainId: guest?['captainId'] as String?,
      guestTeamLogo: guest != null
          ? LogoConfig.fromJson(guest['logoConfig'] as Map<String, dynamic>?)
          : null,
      pickupPlayersCount: pickupList?.length ?? 0,
    );
  }
}
