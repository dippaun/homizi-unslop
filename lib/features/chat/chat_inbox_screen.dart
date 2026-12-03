import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:homizi/core/ids/uuid_id.dart';
import 'package:homizi/core/l10n/translate.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/core/routing/route_paths.dart';
import 'package:homizi/core/supabase/missing_relation.dart';
import 'package:homizi/core/theme/homizi_colors.dart';
import 'package:homizi/core/widgets/homizi_home_bar.dart';
import 'package:homizi/core/widgets/listing_widgets.dart';
import 'package:homizi/core/widgets/split_section.dart';
import 'package:homizi/features/chat/chat_repository.dart';
import 'package:homizi/features/chat/domain/chat_format.dart';
import 'package:homizi/features/chat/domain/chat_rules.dart';
import 'package:homizi/features/chat/domain/thread_state.dart';
import 'package:homizi/features/chat/open_profile_chat.dart';
import 'package:homizi/features/chat/opened_direct_chats.dart';
import 'package:homizi/features/chat/thread_gateway.dart';
import 'package:homizi/features/chat/thread_providers.dart';
import 'package:homizi/features/discovery/poster_badge.dart';
import 'package:homizi/features/post_property/partner_property_chats.dart';
import 'package:homizi/features/post_property/partner_shell.dart';
import 'package:homizi/features/post_property/pg_owner_mode.dart';
import 'package:homizi/features/roles/role_provider.dart';
import 'package:homizi/features/shell/min_touch.dart';
import 'package:homizi/ui/kit/kit.dart';
import 'package:homizi/ui/kit/motion/homizi_refresh.dart';

/// Conversations for the signed-in person, or the on-device demo when there
/// is no session. Opening a row uses the same thread as match chat.
class ChatInboxScreen extends ConsumerStatefulWidget {
  const ChatInboxScreen({this.embedded = false, super.key});

  /// Hides the app bar when the inbox sits inside the tenant Likes tab.
  final bool embedded;

  @override
  ConsumerState<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends ConsumerState<ChatInboxScreen> {
  final _search = TextEditingController();
  final _pager = HomiziWindowPager<ConversationPreview>(pageSize: 8);
  var _loading = true;
  String? _error;
  List<ConversationPreview> _rows = const [];
  StreamSubscription<void>? _live;
  StreamSubscription<void>? _direct;

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
    unawaited(_load());
  }

  @override
  void dispose() {
    unawaited(_live?.cancel());
    unawaited(_direct?.cancel());
    _pager.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await _rowsForInbox();
      if (!mounted) {
        return;
      }
      setState(() {
        _rows = rows;
        _loading = false;
        _error = null;
      });
      _bind();
    } on ThreadFailure catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } on ChatFailure catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = error.message;
      });
    }
  }

  bool get _hostDesk {
    final role = ref.read(currentRoleProvider);
    return pgOwnerActive(ref.read(pgOwnerModeProvider)) ||
        role == HomiziRole.host ||
        role == HomiziRole.broker;
  }

  Future<List<ConversationPreview>> _rowsForInbox() async {
    final gateway = ref.read(threadGatewayProvider);
    final repo = ref.read(chatRepositoryProvider);
    if (_hostDesk) {
      if (repo == null) {
        return _withOpened(const []);
      }
      try {
        return _withOpened(await repo.listConversations());
      } on ChatFailure catch (error) {
        if (isMissingRelation(error) ||
            error.message == unavailableYetMessage) {
          return _withOpened(const []);
        }
        rethrow;
      }
    }
    if (repo == null) {
      return _withOpened(await gateway.listConversations());
    }
    try {
      final remote = await repo.listConversations();
      final local = await gateway.listConversations();
      final seen = <String>{
        for (final row in remote)
          if (row.otherUserId != null) row.otherUserId!,
      };
      return _withOpened([
        ...remote,
        for (final row in local)
          if (!isUuid(row.matchId) &&
              (row.otherUserId == null || seen.add(row.otherUserId!)))
            row,
      ]);
    } on ChatFailure catch (error) {
      if (isMissingRelation(error) || error.message == unavailableYetMessage) {
        return _withOpened(await gateway.listConversations());
      }
      rethrow;
    }
  }

  List<ConversationPreview> _withOpened(List<ConversationPreview> rows) {
    return mergeOpenedDirectChats(rows, ref.read(openedDirectChatsProvider));
  }

  void _bind() {
    unawaited(_live?.cancel());
    unawaited(_direct?.cancel());
    _live = ref
        .read(threadGatewayProvider)
        .watchInbox()
        .listen((_) => unawaited(_load()), onError: (_) {});
    final repo = ref.read(chatRepositoryProvider);
    if (repo != null) {
      _direct = repo.watchInbox().listen(
        (_) => unawaited(_load()),
        onError: (_) {},
      );
    }
  }

  List<ConversationPreview> get _visible {
    final query = _search.text.trim().toLowerCase();
    return [
      for (final row in _rows)
        if (query.isEmpty ||
            row.name.toLowerCase().contains(query) ||
            row.lastMessage.toLowerCase().contains(query) ||
            (row.listingTitle?.toLowerCase().contains(query) ?? false))
          row,
    ];
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(openedDirectChatsProvider, (previous, next) {
      if (previous != next) {
        unawaited(_load());
      }
    });
    final partnerDesk =
        ref.watch(partnerShellProvider) &&
        ref.watch(currentRoleProvider) == HomiziRole.broker;
    if (partnerDesk && !widget.embedded) {
      return const PartnerPropertyChats();
    }
    final now = DateTime.now();
    final visible = _visible;
    return MinTouchScope(
      child: Scaffold(
        key: const Key('chat-inbox-screen'),
        backgroundColor: HomiziColors.white,
        appBar: widget.embedded ? null : const HomiziHomeBar(),
        body: _loading
            ? Semantics(
                label: homiziText(context, 'Opening the conversation…'),
                child: KeyedSubtree(
                  key: const Key('loading-state'),
                  child: _InboxSkeleton(row: _thread),
                ),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: TextField(
                      key: const Key('chat-inbox-search'),
                      controller: _search,
                      decoration: InputDecoration(
                        hintText: homiziText(context, 'Search conversations'),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: HomiziColors.muted,
                        ),
                        filled: true,
                        fillColor: HomiziColors.mist,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: const BorderSide(
                            color: HomiziColors.accent,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Text(
                      homiziText(
                        context,
                        'Messages stay on Homizi. A phone number, an email, or a WhatsApp link is not sent.',
                      ),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: HomiziColors.muted,
                      ),
                    ),
                  ),
                  if (_error != null && _rows.isEmpty)
                    Expanded(
                      child: Center(
                        child: HomiziStateCard(
                          key: const Key('chat-inbox-error'),
                          isError: true,
                          icon: Icons.cloud_off_outlined,
                          title: 'Conversations did not load',
                          message: _error!,
                          actionLabel: 'Try again',
                          onAction: () {
                            setState(() => _loading = true);
                            unawaited(_load());
                          },
                        ),
                      ),
                    )
                  else ...[
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: LiveNotice(
                          message: homiziText(context, _error!),
                        ),
                      ),
                    Expanded(child: _sections(context, visible, now)),
                  ],
                ],
              ),
      ),
    );
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  Widget _sections(
    BuildContext context,
    List<ConversationPreview> visible,
    DateTime now,
  ) {
    final searching = _search.text.trim().isNotEmpty;
    final paging = _pager.stateFor(visible, resetKey: _search.text.trim());
    final shown = visible.take(_pager.loaded).toList();
    final roommateTotal = visible.where(_roommateChat).length;
    final roommates = [
      for (final row in shown)
        if (_roommateChat(row)) row,
    ];
    final flats = [
      for (final row in shown)
        if (!_roommateChat(row)) row,
    ];
    return HomiziRefresh(
      onRefresh: _load,
      child: ListView(
        key: const Key('chat-inbox-list'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: homiziStaggered([
          SplitSection(
            sectionKey: const Key('chat-section-roommates'),
            icon: Icons.groups_outlined,
            title: 'Roommates',
            count: roommateTotal,
            tint: HomiziColors.homiziLavender,
            accent: HomiziColors.homiziPurple,
            emptyLine: searching
                ? 'No roommate chats match this search.'
                : 'No roommate chats yet. Message someone from their profile.',
            children: [for (final row in roommates) _thread(context, row, now)],
          ),
          SplitSection(
            sectionKey: const Key('chat-section-flats'),
            icon: Icons.apartment_outlined,
            title: 'Flats',
            count: visible.length - roommateTotal,
            tint: HomiziColors.accentWash,
            accent: HomiziColors.logoOrange,
            emptyLine: searching
                ? 'No flat chats match this search.'
                : 'No flat chats yet. Message an owner, broker, or PG from their listing.',
            children: [for (final row in flats) _thread(context, row, now)],
          ),
          if (_pager.hasMore)
            _InboxPageFooter(
              key: ValueKey('chat-inbox-more-${_pager.loaded}'),
              loading: paging.isLoading,
              failed: paging.error != null,
              onVisible: () => _pager.fetchNext(_rebuild),
              onRetry: () => _pager.retry(_rebuild),
              row: _thread,
            ),
        ]),
      ),
    );
  }

  Widget _thread(BuildContext context, ConversationPreview row, DateTime now) {
    final name = containsContactText(row.name) ? 'Match' : row.name;
    final title =
        row.listingTitle != null && !containsContactText(row.listingTitle!)
        ? row.listingTitle!
        : null;
    return InkWell(
      key: Key('chat-thread-${row.matchId}'),
      onTap: () {
        final other = row.otherUserId;
        final direct = row.matchId.startsWith('direct:');
        if (other != null && other.isNotEmpty && (isUuid(other) || direct)) {
          unawaited(
            openProfileChat(
              context,
              ref,
              otherUserId: other,
              name: name,
              avatarUrl: row.avatarUrl,
              listingId: row.listingId,
              listingTitle: title,
            ),
          );
          return;
        }
        context.push(
          RoutePaths.inboxChat(
            row.matchId,
            name: name,
            title: title,
            otherUserId: row.otherUserId,
            avatar: row.avatarUrl,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            HostAvatar(name: name, photoRef: row.avatarUrl),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          homiziText(context, name),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: HomiziColors.ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (row.posterKind != null) ...[
                        const SizedBox(width: 6),
                        PosterKindBadge(kind: row.posterKind!),
                      ],
                    ],
                  ),
                  if (title != null)
                    Text(
                      homiziText(context, title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: HomiziColors.muted),
                    ),
                  Text(
                    homiziText(context, row.lastMessage),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: HomiziColors.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatChatListTime(row.lastAt, now),
                  style: const TextStyle(
                    color: HomiziColors.muted,
                    fontSize: 12,
                  ),
                ),
                if (row.unread > 0) ...[
                  const SizedBox(height: 6),
                  _UnreadBadge(
                    count: row.unread,
                    badgeKey: Key('chat-unread-${row.matchId}'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

final _sampleRows = [
  for (var i = 0; i < 6; i++)
    ConversationPreview(
      matchId: 'skeleton-$i',
      name: 'Placeholder name',
      lastMessage: 'A placeholder message that fills the row',
      lastAt: DateTime(2026),
      unread: 0,
      listingTitle: 'Placeholder listing',
    ),
];

/// The inbox while it loads: real conversation rows on placeholder data.
class _InboxSkeleton extends StatelessWidget {
  const _InboxSkeleton({required this.row});

  final Widget Function(BuildContext, ConversationPreview, DateTime) row;

  @override
  Widget build(BuildContext context) {
    final now = DateTime(2026);
    return HomiziSkeleton(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          for (final sample in _sampleRows)
            IgnorePointer(child: row(context, sample, now)),
        ],
      ),
    );
  }
}

/// End of the loaded inbox rows. When it scrolls into reach it asks for the
/// next page, and shows a skeleton row (or a retry) while it waits.
class _InboxPageFooter extends StatefulWidget {
  const _InboxPageFooter({
    required this.loading,
    required this.failed,
    required this.onVisible,
    required this.onRetry,
    required this.row,
    super.key,
  });

  final bool loading;
  final bool failed;
  final VoidCallback onVisible;
  final VoidCallback onRetry;
  final Widget Function(BuildContext, ConversationPreview, DateTime) row;

  @override
  State<_InboxPageFooter> createState() => _InboxPageFooterState();
}

class _InboxPageFooterState extends State<_InboxPageFooter> {
  @override
  void initState() {
    super.initState();
    if (!widget.failed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onVisible();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.failed) {
      return HomiziStateCard(
        key: const Key('chat-inbox-next-page-error'),
        isError: true,
        icon: Icons.cloud_off_outlined,
        title: 'Could not load more',
        message: 'The rest of your conversations did not load.',
        actionLabel: 'Try again',
        onAction: widget.onRetry,
      );
    }
    return HomiziSkeleton(
      key: const Key('chat-inbox-next-page-skeleton'),
      child: IgnorePointer(
        child: widget.row(context, _sampleRows.first, DateTime(2026)),
      ),
    );
  }
}

bool _roommateChat(ConversationPreview row) {
  final kind = (row.posterKind ?? '').trim().toLowerCase();
  if (kind == 'room_sharer' || kind == 'roommate' || kind == 'flatmate') {
    return true;
  }
  if (kind == 'owner' || kind == 'pg' || kind == 'broker' || kind == 'host') {
    return false;
  }
  return (row.listingId ?? '').trim().isEmpty;
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count, required this.badgeKey});

  final int count;
  final Key badgeKey;

  @override
  Widget build(BuildContext context) {
    final label = count > 9 ? '9+' : '$count';
    return DecoratedBox(
      key: badgeKey,
      decoration: const BoxDecoration(
        color: HomiziColors.accent,
        shape: BoxShape.circle,
      ),
      child: SizedBox(
        width: 22,
        height: 22,
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              color: HomiziColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
