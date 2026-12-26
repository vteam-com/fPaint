/// Tells an async result whether it is still wanted.
///
/// Take a ticket with [begin] (or read [current]) before awaiting and check it
/// with [isCurrent] afterwards. A later [begin] or an [invalidate] makes every
/// earlier ticket stale, so a slow result never overwrites a newer one and
/// never outlives a cancel or an edit.
class StaleRequestGuard {
  int _latest = 0;

  /// Starts a request and returns its ticket, staling every earlier one.
  int begin() => ++_latest;

  /// The latest ticket, for work that must be dropped by a later [invalidate]
  /// but does not itself supersede requests already in flight.
  int get current => _latest;

  /// Stales every outstanding ticket.
  void invalidate() => _latest++;

  /// Whether [ticket] still belongs to the latest request.
  bool isCurrent(int ticket) => ticket == _latest;
}
