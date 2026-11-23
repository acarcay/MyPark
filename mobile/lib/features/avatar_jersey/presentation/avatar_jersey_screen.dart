import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import 'avatar_editor_screen.dart';
import 'team_and_jersey_designer_screen.dart';

class AvatarJerseyScreen extends ConsumerWidget {
  const AvatarJerseyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.studioTitle),
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              Tab(
                icon: const Icon(Icons.person_outline),
                text: s.avatarEditorTab,
              ),
              Tab(
                icon: const Icon(Icons.checkroom_outlined),
                text: s.teamJerseyTab,
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            AvatarEditorScreen(showAppBar: false),
            TeamAndJerseyDesignerScreen(showAppBar: false),
          ],
        ),
      ),
    );
  }
}
