import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/courts_repository.dart';
import '../domain/court_models.dart';
import 'widgets/add_court_sheet.dart';
import 'widgets/court_bottom_sheet.dart';
import 'widgets/court_marker_generator.dart';

enum _CourtFilter { all, live, openMatches, tartan }

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  // Default fallback coordinates (Kadikoy Yogurtcu Parki, Istanbul)
  static const double _defaultLat = 40.9852;
  static const double _defaultLng = 29.0332;

  MapboxMap? _mapboxMap;
  PointAnnotationManager? _pointAnnotationManager;
  Cancelable? _tapSubscription;

  double _currentLat = _defaultLat;
  double _currentLng = _defaultLng;
  double? _lastFetchedLat;
  double? _lastFetchedLng;

  bool _isLoadingCourts = false;
  bool _isDropPinMode = false;
  String? _mapError;
  _CourtFilter _activeFilter = _CourtFilter.all;
  List<CourtSummary> _courts = const [];
  final Map<String, CourtSummary> _annotationCourtMap = {};

  List<CourtSummary> get _filteredCourts {
    switch (_activeFilter) {
      case _CourtFilter.live:
        return _courts.where((c) => c.activePlayersCount > 0).toList();
      case _CourtFilter.openMatches:
        return _courts.where((c) => c.upcomingOpenMatchesCount > 0).toList();
      case _CourtFilter.tartan:
        return _courts.where((c) => c.surfaceType == 'TARTAN').toList();
      case _CourtFilter.all:
        return _courts;
    }
  }

  @override
  void initState() {
    super.initState();
    _initUserLocation();
  }

  @override
  void dispose() {
    _tapSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initUserLocation() async {
    try {
      final serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await _fetchNearbyCourts(_currentLat, _currentLng);
        return;
      }

      var permission = await geo.Geolocator.checkPermission();
      if (permission == geo.LocationPermission.denied) {
        permission = await geo.Geolocator.requestPermission();
      }

      if (permission == geo.LocationPermission.whileInUse ||
          permission == geo.LocationPermission.always) {
        final pos = await geo.Geolocator.getCurrentPosition(
          locationSettings: const geo.LocationSettings(
            accuracy: geo.LocationAccuracy.high,
          ),
        );
        _currentLat = pos.latitude;
        _currentLng = pos.longitude;

        await _mapboxMap?.flyTo(
          CameraOptions(
            center: Point(coordinates: Position(_currentLng, _currentLat)),
            zoom: 13.5,
            pitch: 0,
          ),
          MapAnimationOptions(duration: 900),
        );
      }
    } catch (_) {}

    await _fetchNearbyCourts(_currentLat, _currentLng);
  }

  Future<void> _onMapCreated(MapboxMap mapboxMap) async {
    _mapboxMap = mapboxMap;

    await mapboxMap.setCamera(
      CameraOptions(
        center: Point(coordinates: Position(_currentLng, _currentLat)),
        zoom: 12.8,
      ),
    );

    await mapboxMap.location.updateSettings(
      LocationComponentSettings(
        enabled: true,
        pulsingEnabled: true,
        pulsingColor: AppColors.primary.toARGB32(),
        pulsingMaxRadius: 30.0,
        showAccuracyRing: true,
        accuracyRingColor:
            AppColors.secondary.withValues(alpha: 0.20).toARGB32(),
        accuracyRingBorderColor: AppColors.secondary.toARGB32(),
      ),
    );

    final manager = await mapboxMap.annotations.createPointAnnotationManager();
    await manager.setIconAllowOverlap(true);
    _pointAnnotationManager = manager;

    _tapSubscription = manager.tapEvents(
      onTap: (PointAnnotation annotation) {
        final court = _annotationCourtMap[annotation.id];
        if (court != null) {
          _onCourtMarkerTapped(court);
        }
      },
    );

    if (_filteredCourts.isNotEmpty) {
      await _renderCourtMarkers(_filteredCourts);
    }
  }

  Future<void> _onMapIdle(MapIdleEventData _) async {
    final mapboxMap = _mapboxMap;
    if (mapboxMap == null) return;

    try {
      final cameraState = await mapboxMap.getCameraState();
      final coords = cameraState.center.coordinates;
      final lng = coords.lng.toDouble();
      final lat = coords.lat.toDouble();

      _currentLat = lat;
      _currentLng = lng;

      if (_lastFetchedLat == null || _lastFetchedLng == null) {
        await _fetchNearbyCourts(lat, lng);
        return;
      }

      final distanceMovedMeters = geo.Geolocator.distanceBetween(
        _lastFetchedLat!,
        _lastFetchedLng!,
        lat,
        lng,
      );

      if (distanceMovedMeters > 600) {
        await _fetchNearbyCourts(lat, lng);
      }
    } catch (_) {}
  }

  Future<void> _fetchNearbyCourts(double lat, double lng) async {
    if (_isLoadingCourts) return;
    if (mounted) {
      setState(() => _isLoadingCourts = true);
    }

    _lastFetchedLat = lat;
    _lastFetchedLng = lng;

    try {
      final courts = await ref.read(courtsRepositoryProvider).fetchNearbyCourts(
            lat: lat,
            lng: lng,
            radiusKm: 50,
          );
      if (!mounted) return;
      setState(() {
        _courts = courts;
      });
      await _renderCourtMarkers(_filteredCourts);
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
        setState(() => _isLoadingCourts = false);
      }
    }
  }

  Future<void> _setFilter(_CourtFilter filter) async {
    HapticFeedback.selectionClick();
    setState(() => _activeFilter = filter);
    await _renderCourtMarkers(_filteredCourts);
  }

  Future<void> _renderCourtMarkers(List<CourtSummary> courts) async {
    final manager = _pointAnnotationManager;
    if (manager == null) return;

    await manager.deleteAll();
    _annotationCourtMap.clear();

    for (final court in courts) {
      final bytes = await CourtMarkerGenerator.buildMarkerBytes(
        openMatchesCount: court.upcomingOpenMatchesCount,
        activePlayersCount: court.activePlayersCount,
      );

      final annotation = await manager.create(
        PointAnnotationOptions(
          geometry: Point(
            coordinates: Position(court.longitude, court.latitude),
          ),
          image: bytes,
          iconSize: 0.85,
          iconAnchor: IconAnchor.BOTTOM,
        ),
      );
      _annotationCourtMap[annotation.id] = court;
    }
  }

  Future<void> _onCourtMarkerTapped(CourtSummary court) async {
    HapticFeedback.lightImpact();
    final screenHeight = MediaQuery.of(context).size.height;

    await _mapboxMap?.flyTo(
      CameraOptions(
        center: Point(
          coordinates: Position(court.longitude, court.latitude),
        ),
        zoom: 16.5,
        pitch: 45.0,
        padding: MbxEdgeInsets(
          top: 40,
          left: 0,
          bottom: screenHeight * 0.56,
          right: 0,
        ),
      ),
      MapAnimationOptions(duration: 1100),
    );

    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => CourtBottomSheet(
        courtSummary: court,
        onMatchUpdated: () => _fetchNearbyCourts(_currentLat, _currentLng),
      ),
    );

    await _mapboxMap?.easeTo(
      CameraOptions(
        pitch: 0.0,
        padding: MbxEdgeInsets(top: 0, left: 0, bottom: 0, right: 0),
      ),
      MapAnimationOptions(duration: 600),
    );
  }

  Future<void> _jumpToCity(double lat, double lng) async {
    HapticFeedback.lightImpact();
    _currentLat = lat;
    _currentLng = lng;
    await _mapboxMap?.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(lng, lat)),
        zoom: 12.2,
        pitch: 0,
      ),
      MapAnimationOptions(duration: 900),
    );
    await _fetchNearbyCourts(lat, lng);
  }

  Future<void> _confirmDropPinAndCreateCourt() async {
    final cameraState = await _mapboxMap?.getCameraState();
    final lat = cameraState?.center.coordinates.lat.toDouble() ?? _currentLat;
    final lng = cameraState?.center.coordinates.lng.toDouble() ?? _currentLng;

    if (!mounted) return;

    final createdCourt = await showModalBottomSheet<CourtSummary>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => AddCourtSheet(
        latitude: lat,
        longitude: lng,
      ),
    );

    if (createdCourt != null) {
      setState(() => _isDropPinMode = false);
      await _fetchNearbyCourts(lat, lng);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Court "${createdCourt.name}" added to the map!'),
          ),
        );
      }
    }
  }

  Widget _buildFilterChip({
    required String label,
    required _CourtFilter filter,
    Color activeColor = AppColors.primary,
  }) {
    final selected = _activeFilter == filter;
    return GestureDetector(
      onTap: () => _setFilter(filter),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: selected
                  ? activeColor.withValues(alpha: 0.90)
                  : AppColors.surface.withValues(alpha: 0.78),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? activeColor
                    : Colors.white.withValues(alpha: 0.14),
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final textTheme = Theme.of(context).textTheme;
    final visibleCourts = _filteredCourts;
    final hotCourts = visibleCourts.take(8).toList();
    // With Scaffold(extendBody: true), MediaQuery.padding.bottom already includes the floating nav bar height.
    final navTopEdge = MediaQuery.of(context).padding.bottom;
    final hasCarousel = !_isDropPinMode && hotCourts.isNotEmpty;

    return Scaffold(
      body: Stack(
        children: [
          // 1. Dark-mode Mapbox Map
          MapWidget(
            key: const ValueKey('myparkzone_map'),
            styleUri: MapboxStyles.DARK,
            viewport: CameraViewportState(
              center: Point(
                coordinates: Position(_currentLng, _currentLat),
              ),
              zoom: 12.8,
            ),
            onMapCreated: _onMapCreated,
            onStyleLoadedListener: (_) {
              if (_mapError != null && mounted) {
                setState(() => _mapError = null);
              }
              if (_filteredCourts.isNotEmpty) {
                _renderCourtMarkers(_filteredCourts);
              }
            },
            onMapLoadErrorListener: (error) {
              if (mounted) {
                setState(() => _mapError = error.message);
              }
            },
            onMapIdleListener: _onMapIdle,
          ),

          if (_mapError != null)
            Positioned(
              top: 145,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Mapbox Error: $_mapError',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),

          // 2. Top Glassmorphism HUD Bar + Filter Chips
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface.withValues(alpha: 0.80),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.sports_basketball,
                              color: AppColors.primary,
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'MYPARKZONE RADAR',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.titleLarge,
                                  ),
                                  Text(
                                    s.courtsActiveInRange(visibleCourts.length),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.secondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (_isLoadingCourts)
                              const Padding(
                                padding: EdgeInsets.only(right: 6),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            PopupMenuButton<String>(
                              tooltip: 'Jump to City',
                              icon: const Icon(
                                Icons.location_city,
                                color: AppColors.secondary,
                              ),
                              color: AppColors.surfaceElevated,
                              onSelected: (city) {
                                switch (city) {
                                  case 'ist_anadolu':
                                    _jumpToCity(40.9800, 29.0450);
                                    break;
                                  case 'ist_avrupa':
                                    _jumpToCity(41.0520, 29.0150);
                                    break;
                                  case 'izmir_ksk':
                                    _jumpToCity(38.4560, 27.1050);
                                    break;
                                  case 'izmir_merkez':
                                    _jumpToCity(38.4200, 27.1400);
                                    break;
                                  case 'ankara':
                                    _jumpToCity(39.9278, 32.8369);
                                    break;
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'ist_anadolu',
                                  child:
                                      Text('🏀 İstanbul • Anadolu (Kadıköy)'),
                                ),
                                PopupMenuItem(
                                  value: 'ist_avrupa',
                                  child:
                                      Text('🏀 İstanbul • Avrupa (Beşiktaş)'),
                                ),
                                PopupMenuItem(
                                  value: 'izmir_ksk',
                                  child:
                                      Text('🏀 İzmir • Karşıyaka / Bostanlı'),
                                ),
                                PopupMenuItem(
                                  value: 'izmir_merkez',
                                  child: Text('🏀 İzmir • Alsancak / Göztepe'),
                                ),
                                PopupMenuItem(
                                  value: 'ankara',
                                  child: Text('🏀 Ankara'),
                                ),
                              ],
                            ),
                            IconButton(
                              tooltip: 'Avatar & Jersey Studio',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.checkroom,
                                color: AppColors.secondary,
                              ),
                              onPressed: () => context.push('/avatar-jersey'),
                            ),
                            IconButton(
                              tooltip: 'Sign Out',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.logout,
                                color: AppColors.textSecondary,
                              ),
                              onPressed: () => ref
                                  .read(authControllerProvider.notifier)
                                  .logout(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Quick Filter Chip Bar
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          label: s.filterAll,
                          filter: _CourtFilter.all,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: s.filterLive,
                          filter: _CourtFilter.live,
                          activeColor: AppColors.success,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: s.filterOpen,
                          filter: _CourtFilter.openMatches,
                          activeColor: AppColors.primary,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: s.filterTartan,
                          filter: _CourtFilter.tartan,
                          activeColor: AppColors.secondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Center Crosshair Pin when in Drop-Pin Mode
          if (_isDropPinMode)
            IgnorePointer(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Text(
                        s.panMapPrompt,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Icon(
                      Icons.location_on,
                      size: 46,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ),

          // 4. Action Row (GPS + Add Court) — smoothly sits right above carousel or nav bar
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            left: 16,
            right: 16,
            bottom: hasCarousel ? navTopEdge + 106 : navTopEdge + 10,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!_isDropPinMode)
                  FloatingActionButton.small(
                    heroTag: 'recenter_gps_fab',
                    backgroundColor: AppColors.surface.withValues(alpha: 0.92),
                    foregroundColor: AppColors.secondary,
                    onPressed: _initUserLocation,
                    child: const Icon(Icons.my_location),
                  )
                else
                  const SizedBox.shrink(),
                if (_isDropPinMode)
                  Flexible(
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        FloatingActionButton.extended(
                          heroTag: 'cancel_pin_fab',
                          backgroundColor: AppColors.surfaceElevated,
                          foregroundColor: AppColors.textSecondary,
                          onPressed: () =>
                              setState(() => _isDropPinMode = false),
                          label: Text(s.cancel),
                        ),
                        FloatingActionButton.extended(
                          heroTag: 'confirm_pin_fab',
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.textPrimary,
                          onPressed: _confirmDropPinAndCreateCourt,
                          icon: const Icon(Icons.check),
                          label: Text(s.confirmPin),
                        ),
                      ],
                    ),
                  )
                else
                  FloatingActionButton.extended(
                    heroTag: 'drop_court_pin_fab',
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      setState(() => _isDropPinMode = true);
                    },
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: Text(s.addCourt),
                  ),
              ],
            ),
          ),

          // 5. "Hot Courts" Horizontal Carousel — sits 8px above Floating Nav Bar
          if (hasCarousel)
            Positioned(
              left: 0,
              right: 0,
              bottom: navTopEdge + 6,
              child: SizedBox(
                height: 92,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: hotCourts.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (ctx, idx) {
                    final court = hotCourts[idx];
                    final isHot = court.upcomingOpenMatchesCount > 0 ||
                        court.activePlayersCount > 0;
                    return GestureDetector(
                      onTap: () => _onCourtMarkerTapped(court),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            width: 220,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surface.withValues(alpha: 0.86),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isHot
                                    ? AppColors.primary.withValues(alpha: 0.65)
                                    : Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        court.name.toUpperCase(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.titleMedium
                                            ?.copyWith(fontSize: 13),
                                      ),
                                    ),
                                    if (court.isVerified)
                                      const Icon(
                                        Icons.verified,
                                        size: 14,
                                        color: AppColors.secondary,
                                      ),
                                  ],
                                ),
                                Text(
                                  '${court.surfaceType} • ${court.hoopCount} Hoops • ${court.distanceKm.toStringAsFixed(1)} km',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.bodySmall
                                      ?.copyWith(fontSize: 11),
                                ),
                                Row(
                                  children: [
                                    if (court.activePlayersCount > 0) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.success
                                              .withValues(alpha: 0.18),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '● ${court.activePlayersCount} LIVE',
                                          style: const TextStyle(
                                            color: AppColors.success,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                    ],
                                    if (court.upcomingOpenMatchesCount > 0)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '⚡ ${court.upcomingOpenMatchesCount} OPEN',
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      )
                                    else if (court.activePlayersCount == 0)
                                      Text(
                                        s.tapToExplore,
                                        style: const TextStyle(
                                          color: AppColors.secondary,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
