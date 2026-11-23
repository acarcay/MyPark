import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

const String _dartDefineMapboxToken = String.fromEnvironment(
  'MAPBOX_ACCESS_TOKEN',
  defaultValue: '',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Allow running even if .env is not present (falls back to --dart-define)
  }

  final envToken = dotenv.env['MAPBOX_ACCESS_TOKEN']?.trim() ?? '';
  final mapboxToken =
      envToken.isNotEmpty ? envToken : _dartDefineMapboxToken;

  if (mapboxToken.isNotEmpty) {
    MapboxOptions.setAccessToken(mapboxToken);
  }

  runApp(const ProviderScope(child: HoopZoneApp()));
}

class HoopZoneApp extends ConsumerWidget {
  const HoopZoneApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'MyParkZone',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      routerConfig: router,
    );
  }
}
