import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/state/app_state.dart';
import '../../shared/infrastructure/api_exception.dart';
import '../domain/model/owner_directory_entry.dart';
import '../infrastructure/assemblers/owner_directory_assembler.dart';
import '../infrastructure/profiles_api.dart';

/// Application service of the owner directory of the technician (US-59): the owners it worked
/// with, and the others it finds by name. Searches wait [debounce] after the last keystroke and a
/// newer search discards the answer of an older one. Without a connection the last list read is
/// kept, read-only; nothing is queued.
class OwnerDirectoryStore extends ChangeNotifier {
  OwnerDirectoryStore._();

  static final OwnerDirectoryStore instance = OwnerDirectoryStore._();

  static const int pageSize = 20;
  static const int searchMinLength = 2;
  static const int searchMaxLength = 100;
  static const Duration debounce = Duration(milliseconds: 300);

  final ProfilesApi _api = ProfilesApi();

  /// The owners read so far, those the technician worked with first.
  List<OwnerDirectoryEntry> owners = [];
  bool isLoading = false;
  bool hasLoaded = false;
  int totalElements = 0;

  /// The text typed, as it was typed.
  String query = '';

  /// Whether only the owners the technician worked with are listed.
  bool workedWithOnly = false;

  /// Last error of a read (the previous list is kept).
  ApiException? loadError;

  int _nextPage = 0;
  int _totalPages = 0;
  int _generation = 0;
  Timer? _debounceTimer;

  bool get hasMore => _nextPage < _totalPages;

  /// Whether the text typed is too short to be searched by.
  bool get queryTooShort => query.trim().length == 1;

  /// The search sent to the backend, empty when the text is too short.
  String get _search {
    final text = query.trim();
    if (text.length < searchMinLength) return '';
    return text.length > searchMaxLength ? text.substring(0, searchMaxLength) : text;
  }

  /// Reads the first page again with the current search.
  Future<void> refresh() {
    _debounceTimer?.cancel();
    return _loadPage(0);
  }

  /// Reads the next page with the current search.
  Future<void> loadMore() => hasMore && !isLoading ? _loadPage(_nextPage) : Future.value();

  /// Changes the text and searches once the technician stops typing.
  void search(String text) {
    if (text == query) return;
    final before = _search;
    query = text;
    notifyListeners();
    _debounceTimer?.cancel();
    if (_search == before) return;
    _debounceTimer = Timer(debounce, () => _loadPage(0));
  }

  /// Lists only the owners the technician worked with, or every match again.
  Future<void> setWorkedWithOnly(bool value) {
    if (value == workedWithOnly) return Future.value();
    workedWithOnly = value;
    notifyListeners();
    return refresh();
  }

  void reset() {
    _debounceTimer?.cancel();
    _generation++;
    owners = [];
    isLoading = false;
    hasLoaded = false;
    totalElements = 0;
    query = '';
    workedWithOnly = false;
    loadError = null;
    _nextPage = 0;
    _totalPages = 0;
    notifyListeners();
  }

  Future<void> _loadPage(int page) async {
    final generation = ++_generation;
    isLoading = true;
    notifyListeners();
    try {
      if (AppState.instance.isOffline) throw const ApiException.network();
      final result = OwnerDirectoryAssembler.toPage(
        await _api.searchOwners(search: _search, workedWith: workedWithOnly, page: page, size: pageSize),
      );
      if (generation != _generation) return;
      owners = page == 0
          ? result.entries
          : [...owners, ...result.entries.where((e) => !owners.any((o) => o.ownerId == e.ownerId))];
      _nextPage = result.page + 1;
      _totalPages = result.totalPages;
      totalElements = result.totalElements;
      hasLoaded = true;
      loadError = null;
    } on ApiException catch (e) {
      if (generation != _generation) return;
      loadError = e;
    } finally {
      if (generation == _generation) {
        isLoading = false;
        notifyListeners();
      }
    }
  }
}
