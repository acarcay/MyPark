import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/map/presentation/map_screen.dart';
import '../../features/matches/presentation/matches_screen.dart';
import '../../features/teams/presentation/teams_screen.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

/// Incremented whenever the user switches tabs in [AppShell] so tabs can refresh data.
final tabRefreshTickProvider = StateProvider<int>((ref) => 0);

class AppShell extends ConsumerStatefulWidget {
  final int initialIndex;

  const AppShell({
    super.key,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late int _currentIndex;

  static const List<Widget> _tabs = [
    MapScreen(),
    TeamsScreen(),
    MatchesScreen(),
  ];

  static const List<({String label, IconData icon, IconData activeIcon})>
      _navItems = [
    (
      label: 'Explore',
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore,
    ),
    (
      label: 'My Squad',
      icon: Icons.groups_2_outlined,
      activeIcon: Icons.groups_2,
    ),
    (
      label: 'Baller',
      icon: Icons.sports_basketball_outlined,
      activeIcon: Icons.sports_basketball,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _selectTab(int idx) {
    if (idx == _currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = idx);
    ref.read(tabRefreshTickProvider.notifier).state++;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final navLabels = [s.navExplore, s.navMySquad, s.navBaller];

    return Scaffold(
      extendBody: _currentIndex == 0,
      body: IndexedStack(
        index: _currentIndex,
        children: _tabs,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: Container(
                height: 64,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.45),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: List.generate(_navItems.length, (idx) {
                    final item = _navItems[idx];
                    final selected = idx == _currentIndex;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _selectTab(idx),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary.withValues(alpha: 0.20)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(22),
                            border: selected
                                ? Border.all(
                                    color: AppColors.primary.withValues(alpha: 0.65),
                                  )
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                selected ? item.activeIcon : item.icon,
                                size: 22,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                              if (selected) ...[
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    navLabels[idx].toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
