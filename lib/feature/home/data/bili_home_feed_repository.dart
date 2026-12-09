import 'package:bilimusic/common/util/format_util.dart';
import 'package:bilimusic/common/util/json_util.dart';
import 'package:bilimusic/common/util/url_util.dart';
import 'package:bilimusic/core/net/bili_client.dart';
import 'package:bilimusic/feature/home/domain/music_ranking_item.dart';

class BiliHomeFeedRepository {
  const BiliHomeFeedRepository(this._client);

  final BiliHttpClient _client;

  Future<List<MusicRankingItem>> fetchHomeFeed({
    int freshIdx = 1,
    int pageSize = 12,
    bool requiresWbi = false,
  }) async {
    final Map<String, dynamic> json = await _client.getJson(
      '/x/web-interface/wbi/index/top/feed/rcmd',
      queryParameters: <String, dynamic>{
        'fresh_type': 4,
        'fresh_idx': freshIdx,
        'ps': pageSize,
      },
      requiresWbi: requiresWbi,
    );

    final Map<String, dynamic> data = _asMap(json['data']);
    final List<dynamic> rawList = data['item'] as List<dynamic>? ?? <dynamic>[];

    return rawList
        .whereType<Map>()
        .map((Map rawItem) {
          final Map<String, dynamic> item = rawItem.map(
            (dynamic key, dynamic value) => MapEntry(key.toString(), value),
          );
          return _mapFeedItem(item);
        })
        .whereType<MusicRankingItem>()
        .toList(growable: false);
  }

  MusicRankingItem? _mapFeedItem(Map<String, dynamic> json) {
    if ((json['goto'] as String?) != 'av') {
      return null;
    }
    final String bvid = json['bvid'] as String? ?? '';
    if (bvid.isEmpty) {
      return null;
    }

    final Map<String, dynamic>? owner = _asNullableMap(json['owner']);
    final Map<String, dynamic>? stat = _asNullableMap(json['stat']);
    final int durationSeconds = (json['duration'] as num? ?? 0).toInt();
    final int playCount = (stat?['view'] as num? ?? 0).toInt();

    return MusicRankingItem(
      // rcmd 不返回 aid，item 里的 id 是推荐流 id 不是 aid，播放只靠 bvid。
      aid: 0,
      bvid: bvid,
      title: (json['title'] as String? ?? '').trim(),
      coverUrl: normalizeHttpUrl(json['pic'] as String? ?? ''),
      author: (owner?['name'] as String? ?? '未知UP主').trim(),
      tagText: '推荐',
      playCountText: '${formatCompactCount(playCount)}播放',
      durationText: _formatDuration(durationSeconds),
    );
  }

  Map<String, dynamic> _asMap(dynamic value) {
    try {
      return asStringKeyedMap(value);
    } on FormatException {
      throw const BiliHomeFeedException(
        'Unexpected home feed response format.',
      );
    }
  }

  Map<String, dynamic>? _asNullableMap(dynamic value) {
    return asNullableStringKeyedMap(value);
  }

  String _formatDuration(int totalSeconds) {
    if (totalSeconds <= 0) {
      return '--:--';
    }
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    final int hours = minutes ~/ 60;
    final int remainingMinutes = minutes % 60;

    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${remainingMinutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    }

    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }
}

class BiliHomeFeedException implements Exception {
  const BiliHomeFeedException(this.message);

  final String message;

  @override
  String toString() => message;
}
