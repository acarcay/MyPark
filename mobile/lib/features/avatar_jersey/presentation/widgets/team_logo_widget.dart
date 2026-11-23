import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../domain/avatar_jersey_models.dart';

class TeamLogoWidget extends StatelessWidget {
  final LogoConfig logoConfig;
  final double size;

  const TeamLogoWidget({
    super.key,
    required this.logoConfig,
    this.size = 96,
  });

  String _buildSvg(LogoConfig config) {
    final p = config.primaryColor;
    final s = config.secondaryColor;

    String innerShape;
    switch (config.iconName) {
      case 'ball':
        innerShape = '''
          <circle cx="50" cy="50" r="24" fill="$s" />
          <path d="M26 50 H74 M50 26 V74 M33 33 Q50 50 33 67 M67 33 Q50 50 67 67" stroke="$p" stroke-width="3.5" fill="none"/>
        ''';
        break;
      case 'flame':
        innerShape = '''
          <path d="M50 22 C62 36 68 46 68 57 C68 68 60 76 50 76 C40 76 32 68 32 57 C32 48 38 40 43 34 C43 42 48 44 50 22 Z" fill="$s"/>
          <circle cx="50" cy="60" r="8" fill="$p"/>
        ''';
        break;
      case 'crown':
        innerShape = '''
          <polygon points="26,66 30,36 43,48 50,30 57,48 70,36 74,66" fill="$s"/>
          <rect x="28" y="68" width="44" height="6" rx="2" fill="$s"/>
        ''';
        break;
      case 'bolt':
        innerShape = '''
          <polygon points="56,22 34,54 48,54 44,78 66,46 52,46" fill="$s"/>
        ''';
        break;
      case 'wings':
        innerShape = '''
          <polygon points="20,38 42,46 36,64 22,54" fill="$s"/>
          <polygon points="80,38 58,46 64,64 78,54" fill="$s"/>
          <circle cx="50" cy="52" r="12" fill="$s"/>
        ''';
        break;
      case 'star':
        innerShape = '''
          <polygon points="50,24 57,41 75,42 61,54 65,72 50,62 35,72 39,54 25,42 43,41" fill="$s"/>
        ''';
        break;
      case 'hoop':
        innerShape = '''
          <rect x="30" y="26" width="40" height="26" rx="3" fill="none" stroke="$s" stroke-width="4"/>
          <rect x="42" y="34" width="16" height="12" fill="none" stroke="$s" stroke-width="2.5"/>
          <ellipse cx="50" cy="54" rx="14" ry="4" fill="none" stroke="$s" stroke-width="3.5"/>
          <path d="M38 56 L42 74 M50 58 V75 M62 56 L58 74" stroke="$s" stroke-width="2.5"/>
        ''';
        break;
      case 'shield':
      default:
        innerShape = '''
          <polygon points="50,24 70,34 66,60 50,74 34,60 30,34" fill="$s"/>
          <polygon points="50,32 62,38 59,56 50,65 41,56 38,38" fill="$p"/>
        ''';
        break;
    }

    return '''
      <svg viewBox="0 0 100 100" xmlns="http://www.w3.org/2000/svg">
        <polygon points="50,4 92,26 84,76 50,96 16,76 8,26" fill="$p" stroke="$s" stroke-width="4"/>
        $innerShape
      </svg>
    ''';
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.string(
        _buildSvg(logoConfig),
        width: size,
        height: size,
      ),
    );
  }
}
