import '../../avatar_jersey/domain/avatar_jersey_models.dart';

class CourtSummary {
  final String id;
  final String name;
  final String? description;
  final double latitude;
  final double longitude;
  final int hoopCount;
  final String surfaceType;
  final bool hasLighting;
  final bool hasNets;
  final int surfaceQuality;
  final bool isVerified;
  final double distanceKm;
  final int upcomingOpenMatchesCount;
  final int activePlayersCount;

  const CourtSummary({
    required this.id,
    required this.name,
    this.description,
    required this.latitude,
    required this.longitude,
    required this.hoopCount,
    required this.surfaceType,
    this.hasLighting = false,
    this.hasNets = true,
    this.surfaceQuality = 4,
    required this.isVerified,
    required this.distanceKm,
    required this.upcomingOpenMatchesCount,
    this.activePlayersCount = 0,
  });

  factory CourtSummary.fromJson(Map<String, dynamic> json) {
    return CourtSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      hoopCount: (json['hoopCount'] as num?)?.toInt() ?? 2,
      surfaceType: (json['surfaceType'] as String?) ?? 'ASPHALT',
      hasLighting: (json['hasLighting'] as bool?) ?? false,
      hasNets: (json['hasNets'] as bool?) ?? true,
      surfaceQuality: (json['surfaceQuality'] as num?)?.toInt() ?? 4,
      isVerified: (json['isVerified'] as bool?) ?? false,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      upcomingOpenMatchesCount:
          (json['upcomingOpenMatchesCount'] as num?)?.toInt() ?? 0,
      activePlayersCount: (json['activePlayersCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class CourtCheckInPlayer {
  final String id;
  final String userId;
  final String username;
  final String? position;
  final int? heightCm;
  final AvatarConfig avatarConfig;
  final DateTime checkedInAt;

  const CourtCheckInPlayer({
    required this.id,
    required this.userId,
    required this.username,
    this.position,
    this.heightCm,
    required this.avatarConfig,
    required this.checkedInAt,
  });

  factory CourtCheckInPlayer.fromJson(Map<String, dynamic> json) {
    final user = (json['user'] as Map<String, dynamic>?) ?? const {};
    return CourtCheckInPlayer(
      id: json['id'] as String,
      userId: json['userId'] as String,
      username: (user['username'] as String?) ?? 'Baller',
      position: user['position'] as String?,
      heightCm: (user['heightCm'] as num?)?.toInt(),
      avatarConfig: AvatarConfig.fromJson(
        user['avatarConfig'] as Map<String, dynamic>?,
      ),
      checkedInAt: DateTime.parse(json['checkedInAt'] as String),
    );
  }
}

class CourtMatchTeam {
  final String id;
  final String name;
  final String tag;
  final String? captainId;
  final LogoConfig logoConfig;

  const CourtMatchTeam({
    required this.id,
    required this.name,
    required this.tag,
    this.captainId,
    required this.logoConfig,
  });

  factory CourtMatchTeam.fromJson(Map<String, dynamic> json) {
    return CourtMatchTeam(
      id: json['id'] as String,
      name: json['name'] as String,
      tag: json['tag'] as String,
      captainId: json['captainId'] as String?,
      logoConfig: LogoConfig.fromJson(
        json['logoConfig'] as Map<String, dynamic>?,
      ),
    );
  }
}

class CourtMatchItem {
  final String id;
  final String courtId;
  final String hostTeamId;
  final String? guestTeamId;
  final String format;
  final DateTime scheduledAt;
  final String status; // OPEN | FULL | COMPLETED | CANCELLED
  final int? hostScore;
  final int? guestScore;
  final CourtMatchTeam hostTeam;
  final CourtMatchTeam? guestTeam;
  final int pickupPlayersCount;

  const CourtMatchItem({
    required this.id,
    required this.courtId,
    required this.hostTeamId,
    this.guestTeamId,
    required this.format,
    required this.scheduledAt,
    required this.status,
    this.hostScore,
    this.guestScore,
    required this.hostTeam,
    this.guestTeam,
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

  factory CourtMatchItem.fromJson(Map<String, dynamic> json) {
    final pickupList = json['pickupPlayers'] as List<dynamic>?;
    return CourtMatchItem(
      id: json['id'] as String,
      courtId: json['courtId'] as String,
      hostTeamId: json['hostTeamId'] as String,
      guestTeamId: json['guestTeamId'] as String?,
      format: (json['format'] as String?) ?? 'THREE_V_THREE',
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      status: (json['status'] as String?) ?? 'OPEN',
      hostScore: (json['hostScore'] as num?)?.toInt(),
      guestScore: (json['guestScore'] as num?)?.toInt(),
      hostTeam: CourtMatchTeam.fromJson(
        json['hostTeam'] as Map<String, dynamic>,
      ),
      guestTeam: json['guestTeam'] != null
          ? CourtMatchTeam.fromJson(json['guestTeam'] as Map<String, dynamic>)
          : null,
      pickupPlayersCount: pickupList?.length ?? 0,
    );
  }
}

class CourtDetail {
  final String id;
  final String name;
  final String? description;
  final double latitude;
  final double longitude;
  final int hoopCount;
  final String surfaceType;
  final bool hasLighting;
  final bool hasNets;
  final int surfaceQuality;
  final bool isVerified;
  final List<CourtMatchItem> matches;
  final List<CourtCheckInPlayer> activeCheckIns;

  const CourtDetail({
    required this.id,
    required this.name,
    this.description,
    required this.latitude,
    required this.longitude,
    required this.hoopCount,
    required this.surfaceType,
    this.hasLighting = false,
    this.hasNets = true,
    this.surfaceQuality = 4,
    required this.isVerified,
    required this.matches,
    this.activeCheckIns = const [],
  });

  factory CourtDetail.fromJson(Map<String, dynamic> json) {
    final rawMatches = (json['matches'] as List<dynamic>?) ?? const [];
    final rawCheckIns = (json['checkIns'] as List<dynamic>?) ?? const [];
    return CourtDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      hoopCount: (json['hoopCount'] as num?)?.toInt() ?? 2,
      surfaceType: (json['surfaceType'] as String?) ?? 'ASPHALT',
      hasLighting: (json['hasLighting'] as bool?) ?? false,
      hasNets: (json['hasNets'] as bool?) ?? true,
      surfaceQuality: (json['surfaceQuality'] as num?)?.toInt() ?? 4,
      isVerified: (json['isVerified'] as bool?) ?? false,
      matches: rawMatches
          .map((m) => CourtMatchItem.fromJson(m as Map<String, dynamic>))
          .toList(),
      activeCheckIns: rawCheckIns
          .map((c) => CourtCheckInPlayer.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }
}
