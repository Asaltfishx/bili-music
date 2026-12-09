import 'package:bilimusic/core/bili/session/bili_session.dart';
import 'package:bilimusic/core/bili/session/bili_session_controller.dart';
import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/home/data/bili_home_feed_repository.dart';
import 'package:bilimusic/feature/home/domain/music_ranking_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<BiliHomeFeedRepository> biliHomeFeedRepositoryProvider =
    Provider<BiliHomeFeedRepository>((Ref ref) {
      return BiliHomeFeedRepository(ref.read(biliClientProvider.notifier));
    });

final AsyncNotifierProvider<HomeFeedController, List<MusicRankingItem>>
homeFeedControllerProvider =
    AsyncNotifierProvider<HomeFeedController, List<MusicRankingItem>>(
      HomeFeedController.new,
    );

class HomeFeedController extends AsyncNotifier<List<MusicRankingItem>> {
  int _freshIdx = 1;
  final Set<String> _seenBvids = <String>{};

  @override
  Future<List<MusicRankingItem>> build() async {
    return _fetchBatch(freshIdx: 1);
  }

  Future<List<MusicRankingItem>> _fetchBatch({required int freshIdx}) async {
    final BiliSession? session = ref.read(biliSessionControllerProvider);
    final bool shouldUseWbi =
        session != null && session.isLoggedIn && session.hasWbiKeys;

    final List<MusicRankingItem> items = await ref
        .read(biliHomeFeedRepositoryProvider)
        .fetchHomeFeed(freshIdx: freshIdx, requiresWbi: shouldUseWbi);

    final List<MusicRankingItem> freshItems = items
        .where((MusicRankingItem item) => !_seenBvids.contains(item.bvid))
        .toList(growable: false);
    final List<MusicRankingItem> resolved = freshItems.isNotEmpty
        ? freshItems
        : items;
    for (final MusicRankingItem item in resolved) {
      _seenBvids.add(item.bvid);
    }
    return resolved;
  }

  Future<void> refresh() async {
    _freshIdx = 1;
    _seenBvids.clear();
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchBatch(freshIdx: 1));
  }

  Future<void> loadNextBatch() async {
    final int nextIdx = _freshIdx + 1;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _fetchBatch(freshIdx: nextIdx));
    if (state.hasValue) {
      _freshIdx = nextIdx;
    }
  }
}
