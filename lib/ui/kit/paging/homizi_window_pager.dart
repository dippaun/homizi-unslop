import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

/// Pause before a next page lands, so the skeleton footer is seen and the
/// new cards do not jump in mid-scroll. `flutter test` gets no pause.
Duration get homiziPageSettle =>
    homiziUnderFlutterTest ? Duration.zero : const Duration(milliseconds: 320);

/// Feeds an infinite-scroll list from a list that is already on the phone.
///
/// Filtering and sorting run on the whole list first. This only decides how
/// many items are on show, one page at a time. The [PagingState] is derived
/// on every build, so a new [resetKey] (a filter or a sort changing) goes
/// back to page one at once, with no empty frame in between.
///
/// A source that can fail or load by page (a server query) can call [fail]
/// and [retry] and the list shows the first-page or next-page error.
class HomiziWindowPager<T> {
  HomiziWindowPager({required this.pageSize, Duration? settle})
    : settle = settle ?? homiziPageSettle;

  final int pageSize;
  final Duration settle;

  String? _key;
  var _shown = 0;
  var _total = 0;
  var _loadingMore = false;
  Object? _error;
  Timer? _timer;

  /// Items on show right now.
  int get loaded => math.min(math.max(_shown, pageSize), _total);

  int get total => _total;

  bool get hasMore => loaded < _total;

  /// The state for [items]. Call it from build.
  PagingState<int, T> stateFor(
    List<T> items, {
    required String resetKey,
    Object? sourceError,
  }) {
    if (_key != resetKey) {
      _key = resetKey;
      _shown = pageSize;
      _loadingMore = false;
      _error = null;
      _timer?.cancel();
    }
    _total = items.length;
    final error = _error ?? (items.isEmpty ? sourceError : null);
    final cap = loaded;
    final pages = <List<T>>[
      for (var start = 0; start < cap; start += pageSize)
        items.sublist(start, math.min(start + pageSize, cap)),
    ];
    return PagingState<int, T>(
      pages: pages.isEmpty ? [<T>[]] : pages,
      keys: [for (var i = 1; i <= math.max(pages.length, 1); i++) i],
      hasNextPage: cap < items.length,
      isLoading: _loadingMore,
      error: error,
    );
  }

  /// Shows the next page. [rebuild] is the owner's setState.
  void fetchNext(VoidCallback rebuild) {
    if (_loadingMore || !hasMore) {
      return;
    }
    _error = null;
    if (settle == Duration.zero) {
      _shown = loaded + pageSize;
      rebuild();
      return;
    }
    _loadingMore = true;
    rebuild();
    _timer?.cancel();
    _timer = Timer(settle, () {
      _shown = loaded + pageSize;
      _loadingMore = false;
      rebuild();
    });
  }

  /// Marks the page that was loading as failed.
  void fail(Object error, VoidCallback rebuild) {
    _timer?.cancel();
    _loadingMore = false;
    _error = error;
    rebuild();
  }

  /// Clears an error and tries again.
  void retry(VoidCallback rebuild) {
    _error = null;
    fetchNext(rebuild);
    if (!_loadingMore) {
      rebuild();
    }
  }

  void dispose() => _timer?.cancel();
}
