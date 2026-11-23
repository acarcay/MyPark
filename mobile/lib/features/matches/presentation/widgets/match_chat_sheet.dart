import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../../../core/l10n/app_strings.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../avatar_jersey/domain/avatar_jersey_models.dart';
import '../../../avatar_jersey/presentation/widgets/player_avatar_widget.dart';
import '../../../map/data/courts_repository.dart';

class MatchChatSheet extends ConsumerStatefulWidget {
  final String matchId;
  final String title;

  const MatchChatSheet({
    super.key,
    required this.matchId,
    required this.title,
  });

  @override
  ConsumerState<MatchChatSheet> createState() => _MatchChatSheetState();
}

class _MatchChatSheetState extends ConsumerState<MatchChatSheet> {
  final _messageCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  io.Socket? _socket;
  bool _isSocketConnected = false;
  List<Map<String, dynamic>> _messages = const [];
  final Set<String> _blockedUserIds = <String>{};
  bool _isLoading = true;
  bool _isSending = false;

  static const List<String> _quickPhrases = [
    '🏀 Hadi maça!',
    '🔥 Hazır gelin',
    '⏱️ 10 dk\'ya sahadayım',
    '👕 Forma rengi ne?',
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialMessages();
    _connectSocket();
  }

  @override
  void dispose() {
    _socket?.emit('match:leave', widget.matchId);
    _socket?.dispose();
    _messageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _connectSocket() async {
    final token = await ref.read(tokenStorageProvider).getToken();
    if (token == null || token.isEmpty || !mounted) return;

    final socket = io.io(
      resolveSocketBaseUrl(),
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .disableAutoConnect()
          .build(),
    );

    socket.onConnect((_) {
      socket.emit('match:join', widget.matchId);
      if (mounted) {
        setState(() => _isSocketConnected = true);
      }
    });

    socket.onDisconnect((_) {
      if (mounted) {
        setState(() => _isSocketConnected = false);
      }
    });

    socket.on('match:new_message', (data) {
      if (!mounted || data is! Map) return;
      final incoming = Map<String, dynamic>.from(data);
      final incomingId = incoming['id'];
      final exists = _messages.any((m) => m['id'] == incomingId);
      if (!exists) {
        setState(() {
          _messages = [..._messages, incoming];
        });
        _scrollToBottom();
      }
    });

    socket.connect();
    _socket = socket;
  }

  Future<void> _loadInitialMessages() async {
    try {
      final msgs = await ref
          .read(courtsRepositoryProvider)
          .fetchMatchMessages(widget.matchId);
      if (!mounted) return;
      setState(() {
        _messages = msgs;
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendMessage([String? presetText]) async {
    final text = (presetText ?? _messageCtrl.text).trim();
    if (text.isEmpty || _isSending) return;

    if (presetText == null) {
      _messageCtrl.clear();
    }

    setState(() => _isSending = true);
    try {
      if (_isSocketConnected && _socket != null) {
        _socket!.emit('match:message', {
          'matchId': widget.matchId,
          'content': text,
        });
      } else {
        final sent = await ref.read(courtsRepositoryProvider).sendMatchMessage(
              matchId: widget.matchId,
              content: text,
            );
        if (mounted && !_messages.any((m) => m['id'] == sent['id'])) {
          setState(() => _messages = [..._messages, sent]);
          _scrollToBottom();
        }
      }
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
        setState(() => _isSending = false);
      }
    }
  }

  String _formatTime(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _showMessageModerationMenu({
    required String userId,
    required String username,
  }) async {
    final s = ref.read(stringsProvider);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flag_outlined, color: AppColors.primary),
              title: Text(s.reportMessage),
              onTap: () => Navigator.of(ctx).pop('report'),
            ),
            ListTile(
              leading: const Icon(Icons.block_rounded, color: AppColors.error),
              title: Text('${s.blockUser} (@$username)'),
              onTap: () => Navigator.of(ctx).pop('block'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;
    if (action == 'report') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.primary,
          content: Text(s.reportSubmittedMsg),
        ),
      );
    } else if (action == 'block') {
      setState(() => _blockedUserIds.add(userId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text(s.userBlockedMsg(username)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = ref.watch(authControllerProvider).user?.id;
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final visibleMessages = _messages.where((m) {
      final user = (m['user'] as Map<String, dynamic>?) ?? const {};
      final uid = user['id'] as String?;
      return uid == null || !_blockedUserIds.contains(uid);
    }).toList();

    return FractionallySizedBox(
      heightFactor: 0.78,
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.forum_outlined, color: AppColors.secondary, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('MATCH LOBBY CHAT', style: textTheme.titleLarge),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: (_isSocketConnected
                                      ? AppColors.success
                                      : AppColors.textSecondary)
                                  .withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _isSocketConnected ? '● LIVE' : 'REST',
                              style: TextStyle(
                                color: _isSocketConnected
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        widget.title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(color: AppColors.border),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    )
                  : visibleMessages.isEmpty
                      ? Center(
                          child: Text(
                            'Henüz mesaj yok. İlk mesajı sen gönder!',
                            style: textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        )
                      : ListView.separated(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: visibleMessages.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (ctx, idx) {
                            final msg = visibleMessages[idx];
                            final user =
                                (msg['user'] as Map<String, dynamic>?) ?? const {};
                            final senderId = (user['id'] as String?) ?? '';
                            final isMe = senderId == currentUserId;
                            final username = (user['username'] as String?) ?? 'Baller';
                            final pos = (user['position'] as String?) ?? 'PG';
                            final avatar = AvatarConfig.fromJson(
                              user['avatarConfig'] as Map<String, dynamic>?,
                            );

                            return GestureDetector(
                              onLongPress: !isMe && senderId.isNotEmpty
                                  ? () => _showMessageModerationMenu(
                                        userId: senderId,
                                        username: username,
                                      )
                                  : null,
                              child: Row(
                              mainAxisAlignment: isMe
                                  ? MainAxisAlignment.end
                                  : MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (!isMe) ...[
                                  PlayerAvatarWidget(
                                    avatarConfig: avatar,
                                    jerseyNumber: pos,
                                    size: 36,
                                    animate: false,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isMe
                                          ? AppColors.primary
                                          : AppColors.surfaceElevated,
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(14),
                                        topRight: const Radius.circular(14),
                                        bottomLeft: Radius.circular(isMe ? 14 : 4),
                                        bottomRight: Radius.circular(isMe ? 4 : 14),
                                      ),
                                      border: isMe
                                          ? null
                                          : Border.all(color: AppColors.border),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: isMe
                                          ? CrossAxisAlignment.end
                                          : CrossAxisAlignment.start,
                                      children: [
                                        if (!isMe)
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: 3),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    '@$username ($pos)',
                                                    overflow: TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      color: AppColors.secondary,
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                                if (senderId.isNotEmpty) ...[
                                                  const SizedBox(width: 6),
                                                  GestureDetector(
                                                    onTap: () =>
                                                        _showMessageModerationMenu(
                                                      userId: senderId,
                                                      username: username,
                                                    ),
                                                    child: const Icon(
                                                      Icons.flag_outlined,
                                                      size: 13,
                                                      color:
                                                          AppColors.textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        Text(
                                          (msg['content'] as String?) ?? '',
                                          style: const TextStyle(
                                            color: AppColors.textPrimary,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _formatTime(msg['createdAt'] as String),
                                          style: TextStyle(
                                            color: isMe
                                                ? Colors.white70
                                                : AppColors.textSecondary,
                                            fontSize: 10,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            );
                          },
                        ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _quickPhrases.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, idx) {
                  final phrase = _quickPhrases[idx];
                  return ActionChip(
                    backgroundColor: AppColors.surfaceElevated,
                    side: const BorderSide(color: AppColors.border),
                    label: Text(
                      phrase,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    onPressed: () => _sendMessage(phrase),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: const InputDecoration(
                      hintText: 'Mesaj yaz...',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: _isSending ? null : () => _sendMessage(),
                  icon: const Icon(Icons.send_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
