import 'package:bilimusic/common/components/status_view.dart';
import 'package:bilimusic/common/components/video_card.dart';
import 'package:bilimusic/common/util/player_util.dart';
import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/feature/favorites/logic/favorites_controller.dart';
import 'package:bilimusic/feature/home/domain/music_ranking_item.dart';
import 'package:bilimusic/feature/home/logic/home_feed_controller.dart';
import 'package:bilimusic/feature/player/domain/playable_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeFeedSection extends ConsumerWidget {
  const HomeFeedSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final AsyncValue<List<MusicRankingItem>> feed = ref.watch(
      homeFeedControllerProvider,
    );
    final bool isLoggedIn =
        ref.watch(biliSessionControllerProvider)?.isLoggedIn ?? false;
    final favoritesState = ref.watch(favoritesControllerProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '为你推荐',
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: colorScheme.onSurface,
                    fontSize: 18,
                    letterSpacing: -1.3,
                    height: 1,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => ref
                    .read(homeFeedControllerProvider.notifier)
                    .loadNextBatch(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('换一批'),
              ),
            ],
          ),
          if (!isLoggedIn)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '登录后按你的喜好推荐，未登录先看热门',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          const SizedBox(height: 16),
          feed.when(
            data: (List<MusicRankingItem> items) {
              if (items.isEmpty) {
                return const StatusView(
                  icon: Icons.video_library_outlined,
                  title: '暂无推荐内容',
                );
              }

              return Column(
                children: items.asMap().entries.map((
                  MapEntry<int, MusicRankingItem> entry,
                ) {
                  final int index = entry.key;
                  final MusicRankingItem item = entry.value;
                  final PlayableItem playableItem = item.toPlayableItem();
                  final bool isFavorite = favoritesState.isLikedVideoPage(
                    aid: item.aid,
                    bvid: item.bvid,
                    page: 1,
                  );

                  return VideoCard(
                    data: VideoCardData(
                      title: item.title,
                      coverUrl: item.coverUrl,
                      primaryMeta: item.author,
                      secondaryMeta:
                          '${item.playCountText} · ${item.durationText}',
                      tag: item.tagText,
                    ),
                    onTap: () => _handleItemTap(context, ref, items, index),
                    isFavorite: isFavorite,
                    playableActions: VideoCardPlayableActions(
                      playableItem: playableItem,
                      isFavorite: isFavorite,
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (Object error, StackTrace stackTrace) {
              return StatusView(
                icon:
                    Icons.signal_wifi_statusbar_connected_no_internet_4_rounded,
                iconColor: colorScheme.error,
                title: '推荐加载失败',
                description: error.toString(),
                onRetry: () =>
                    ref.read(homeFeedControllerProvider.notifier).refresh(),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _handleItemTap(
    BuildContext context,
    WidgetRef ref,
    List<MusicRankingItem> items,
    int index,
  ) async {
    final List<PlayableItem> queue = items
        .map((MusicRankingItem item) => item.toPlayableItem())
        .toList(growable: false);

    await PlayerUtil.playQueueAndOpenPlayer(
      context,
      ref,
      items: queue,
      startIndex: index,
      sourceLabel: '为你推荐',
    );
  }
}
