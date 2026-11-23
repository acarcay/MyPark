import 'package:flutter/material.dart';

Color parseHexColor(String hex, {Color fallback = const Color(0xFFFF5E1A)}) {
  final cleaned = hex.replaceAll('#', '').trim();
  if (cleaned.length == 6) {
    final value = int.tryParse('FF$cleaned', radix: 16);
    if (value != null) return Color(value);
  } else if (cleaned.length == 8) {
    final value = int.tryParse(cleaned, radix: 16);
    if (value != null) return Color(value);
  }
  return fallback;
}

class AvatarPresets {
  AvatarPresets._();

  static const List<String> skinColors = [
    '#FDE7D6',
    '#F9D5B8',
    '#F1C27D',
    '#E5B887',
    '#E0AC69',
    '#C68642',
    '#A5682A',
    '#8D5524',
    '#5C3317',
    '#3B1F0E',
  ];

  static const List<String> hairStyles = [
    'fade',
    'curly_top',
    'braids',
    'dreads',
    'afro',
    'headband_fade',
    'headband_afro',
    'man_bun',
    'mohawk',
    'spiky',
    'buzz',
    'bald',
  ];

  static const List<String> hairColors = [
    '#141414', // Jet Black
    '#2C1E16', // Dark Espresso
    '#4A2E1B', // Chestnut Brown
    '#7B3F1D', // Warm Auburn
    '#B87333', // Copper Bronze
    '#E6BE8A', // Golden Blonde
    '#F3E5AB', // Platinum Blonde
    '#D1D5DB', // Silver Grey
    '#FF5E1A', // Streetball Orange
    '#00E5FF', // Electric Cyan
    '#EF4444', // Crimson Red
    '#A855F7', // Neon Purple
  ];

  static const List<String> facialHairStyles = [
    'none',
    'stubble',
    'goatee',
    'chin_strap',
    'mustache',
    'handlebar',
    'soul_patch',
    'boxed_beard',
    'full_beard',
  ];

  static const List<String> eyewearStyles = [
    'none',
    'shades',
    'sport_visor',
    'goggles',
    'round_glasses',
  ];

  static const List<String> armSleeveStyles = [
    'none',
    'left_sleeve',
    'right_sleeve',
    'both_sleeves',
  ];

  static const List<String> chainStyles = [
    'none',
    'gold_chain',
    'silver_chain',
    'iced_pendant',
  ];

  static const List<String> positions = ['PG', 'SG', 'SF', 'PF', 'C'];

  static const List<String> jerseyPatterns = [
    'solid',
    'striped',
    'hoops',
    'gradient',
    'chevron',
    'sash',
    'halves',
    'lightning',
    'camo',
    'city_grid',
  ];

  static const List<String> logoIcons = [
    'shield',
    'ball',
    'flame',
    'crown',
    'bolt',
    'wings',
    'star',
    'hoop',
  ];

  static const List<String> teamPalette = [
    '#FF5E1A', // Streetball Neon Orange
    '#00E5FF', // Electric Cyan
    '#EF4444', // Crimson Red
    '#FACC15', // Gold Yellow
    '#22C55E', // Neon Green
    '#10B981', // Emerald Mint
    '#3B82F6', // Royal Blue
    '#1E3A8A', // Midnight Navy
    '#A855F7', // Cyber Purple
    '#EC4899', // Hot Pink
    '#F97316', // Sunset Tangerine
    '#84CC16', // Volt Lime
    '#F5F7FA', // Pure White
    '#94A3B8', // Steel Silver
    '#1E2430', // Charcoal
    '#0D0F14', // Deep Asphalt
  ];
}

class AvatarConfig {
  final String skinColor;
  final String hairStyle;
  final String hairColor;
  final String facialHair;
  final String eyewear;
  final String armSleeve;
  final String chain;

  const AvatarConfig({
    this.skinColor = '#C68642',
    this.hairStyle = 'fade',
    this.hairColor = '#141414',
    this.facialHair = 'goatee',
    this.eyewear = 'none',
    this.armSleeve = 'none',
    this.chain = 'none',
  });

  factory AvatarConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const AvatarConfig();
    return AvatarConfig(
      skinColor: (json['skinColor'] as String?) ?? '#C68642',
      hairStyle: (json['hairStyle'] as String?) ?? 'fade',
      hairColor: (json['hairColor'] as String?) ?? '#141414',
      facialHair: (json['facialHair'] as String?) ?? 'none',
      eyewear: (json['eyewear'] as String?) ?? 'none',
      armSleeve: (json['armSleeve'] as String?) ?? 'none',
      chain: (json['chain'] as String?) ?? 'none',
    );
  }

  Map<String, dynamic> toJson() => {
        'skinColor': skinColor,
        'hairStyle': hairStyle,
        'hairColor': hairColor,
        'facialHair': facialHair,
        'eyewear': eyewear,
        'armSleeve': armSleeve,
        'chain': chain,
      };

  AvatarConfig copyWith({
    String? skinColor,
    String? hairStyle,
    String? hairColor,
    String? facialHair,
    String? eyewear,
    String? armSleeve,
    String? chain,
  }) {
    return AvatarConfig(
      skinColor: skinColor ?? this.skinColor,
      hairStyle: hairStyle ?? this.hairStyle,
      hairColor: hairColor ?? this.hairColor,
      facialHair: facialHair ?? this.facialHair,
      eyewear: eyewear ?? this.eyewear,
      armSleeve: armSleeve ?? this.armSleeve,
      chain: chain ?? this.chain,
    );
  }
}

class JerseyConfig {
  final String pattern;
  final String primaryColor;
  final String secondaryColor;
  final String accentColor;

  const JerseyConfig({
    this.pattern = 'striped',
    this.primaryColor = '#FF5E1A',
    this.secondaryColor = '#161A23',
    this.accentColor = '#00E5FF',
  });

  factory JerseyConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const JerseyConfig();
    return JerseyConfig(
      pattern: (json['pattern'] as String?) ?? 'solid',
      primaryColor: (json['primaryColor'] as String?) ?? '#FF5E1A',
      secondaryColor: (json['secondaryColor'] as String?) ?? '#161A23',
      accentColor: (json['accentColor'] as String?) ?? '#00E5FF',
    );
  }

  Map<String, dynamic> toJson() => {
        'pattern': pattern,
        'primaryColor': primaryColor,
        'secondaryColor': secondaryColor,
        'accentColor': accentColor,
      };

  JerseyConfig copyWith({
    String? pattern,
    String? primaryColor,
    String? secondaryColor,
    String? accentColor,
  }) {
    return JerseyConfig(
      pattern: pattern ?? this.pattern,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      accentColor: accentColor ?? this.accentColor,
    );
  }
}

class LogoConfig {
  final String iconName;
  final String primaryColor;
  final String secondaryColor;

  const LogoConfig({
    this.iconName = 'shield',
    this.primaryColor = '#FF5E1A',
    this.secondaryColor = '#00E5FF',
  });

  factory LogoConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const LogoConfig();
    return LogoConfig(
      iconName: (json['iconName'] as String?) ?? 'shield',
      primaryColor: (json['primaryColor'] as String?) ?? '#FF5E1A',
      secondaryColor: (json['secondaryColor'] as String?) ?? '#00E5FF',
    );
  }

  Map<String, dynamic> toJson() => {
        'iconName': iconName,
        'primaryColor': primaryColor,
        'secondaryColor': secondaryColor,
      };

  LogoConfig copyWith({
    String? iconName,
    String? primaryColor,
    String? secondaryColor,
  }) {
    return LogoConfig(
      iconName: iconName ?? this.iconName,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
    );
  }
}
