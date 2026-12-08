import 'dart:async';

import 'view_model.dart';

/// A live list that loads one page at a time.
///
/// [source] returns a live stream of the newest `limit` items. Loading more
/// widens that window by [pageSize] and listens again; the items already
/// shown stay on screen until the bigger window arrives, so nothing flashes.
/// Changes inside the window (a new booking, a status update) arrive live.
///
/// Admin lists used to stream whole collections, which got slower and
/// costlier with every booking; now a screen reads only what it shows.
class PagedListViewModel<T> extends ViewModel {
  PagedListViewModel(this.source, {this.pageSize = defaultPageSize}) {
    _listen();
  }

  static const defaultPageSize = 25;

  final Stream<List<T>> Function(int limit) source;
  final int pageSize;

  StreamSubscription<List<T>>? _subscription;
  int _limit = 0;
  List<T> _items = const [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  Object? _error;

  List<T> get items => _items;

  /// True until the first page arrives.
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;

  /// False once a page came back shorter than asked for.
  bool get hasMore => _hasMore;
  Object? get error => _error;

  /// Asks for the next page. Does nothing at the end of the list or while a
  /// page is already on its way, so it is safe to call on every scroll.
  void loadMore() {
    if (_isLoading || _isLoadingMore || !_hasMore || _error != null) return;
    _isLoadingMore = true;
    _listen();
    notifyListeners();
  }

  void _listen() {
    _limit += pageSize;
    unawaited(_subscription?.cancel());
    _subscription = source(_limit).listen(
      (items) {
        _items = items;
        _hasMore = items.length >= _limit;
        _isLoading = false;
        _isLoadingMore = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _error = error;
        _isLoading = false;
        _isLoadingMore = false;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
