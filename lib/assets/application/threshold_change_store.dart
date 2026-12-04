import 'package:flutter/foundation.dart';

import '../../core/state/app_state.dart';
import '../../shared/infrastructure/api_exception.dart';
import '../domain/model/threshold_change_request.dart';
import '../infrastructure/assemblers/threshold_change_request_assembler.dart';
import '../infrastructure/threshold_change_requests_api.dart';

/// Application service of the threshold change proposals of the technician: propose, follow and
/// cancel. Every action needs a connection: nothing is queued offline or kept for later.
class ThresholdChangeStore extends ChangeNotifier {
  ThresholdChangeStore._();

  static final ThresholdChangeStore instance = ThresholdChangeStore._();

  static const int pageSize = 20;

  final ThresholdChangeRequestsApi _api = ThresholdChangeRequestsApi();

  /// The technician's proposals read so far, newest first.
  List<ThresholdChangeRequest> mine = [];
  bool isLoading = false;
  bool hasLoaded = false;
  int _nextPage = 0;
  int _totalPages = 0;

  /// Last error of a list read (the previous list is kept).
  ApiException? loadError;

  bool get hasMore => _nextPage < _totalPages;

  /// Reads the first page of the technician's proposals again.
  Future<void> refresh() => _loadPage(0);

  /// Reads the next page of the technician's proposals.
  Future<void> loadMore() => hasMore ? _loadPage(_nextPage) : Future.value();

  /// The technician's own pending proposal for a unit, or null when there is none. A pending
  /// proposal of another technician is never returned.
  Future<ThresholdChangeRequest?> pendingFor(int equipmentId) async {
    _ensureOnline();
    final page = await _api.list(statuses: const ['PENDING'], equipmentId: equipmentId, size: 1);
    if (page.content.isEmpty) return null;
    final request = ThresholdChangeRequestAssembler.toEntity(page.content.first);
    _replace(request);
    return request;
  }

  /// Reads one of the technician's proposals.
  Future<ThresholdChangeRequest> load(int requestId) async {
    _ensureOnline();
    final request = ThresholdChangeRequestAssembler.toEntity(await _api.getById(requestId));
    _replace(request);
    return request;
  }

  /// Proposes a new range for a unit. The range in force does not change until the owner approves.
  Future<ThresholdChangeRequest> propose({
    required int equipmentId,
    required double minCelsius,
    required double maxCelsius,
    required String reason,
  }) async {
    _ensureOnline();
    final resource = await _api.propose(
      equipmentId,
      ThresholdChangeRequestAssembler.toProposeResource(minCelsius: minCelsius, maxCelsius: maxCelsius, reason: reason),
    );
    final request = ThresholdChangeRequestAssembler.toEntity(resource);
    _replace(request);
    return request;
  }

  /// Withdraws one of the technician's pending proposals.
  Future<ThresholdChangeRequest> cancel(ThresholdChangeRequest request) async {
    _ensureOnline();
    final canceled = ThresholdChangeRequestAssembler.toEntity(await _api.cancel(request.id));
    _replace(canceled);
    return canceled;
  }

  void reset() {
    mine = [];
    isLoading = false;
    hasLoaded = false;
    _nextPage = 0;
    _totalPages = 0;
    loadError = null;
    notifyListeners();
  }

  Future<void> _loadPage(int page) async {
    if (isLoading) return;
    isLoading = true;
    notifyListeners();
    try {
      _ensureOnline();
      final result = await _api.list(page: page, size: pageSize);
      final items = result.content.map(ThresholdChangeRequestAssembler.toEntity).toList();
      mine = page == 0 ? items : [...mine.where((r) => !items.any((i) => i.id == r.id)), ...items];
      _nextPage = result.page + 1;
      _totalPages = result.totalPages;
      hasLoaded = true;
      loadError = null;
    } on ApiException catch (e) {
      loadError = e;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void _ensureOnline() {
    if (AppState.instance.isOffline) throw const ApiException.network();
  }

  void _replace(ThresholdChangeRequest request) {
    final index = mine.indexWhere((r) => r.id == request.id);
    if (index >= 0) {
      mine[index] = request;
    } else if (hasLoaded) {
      mine = [request, ...mine];
    }
    notifyListeners();
  }
}
