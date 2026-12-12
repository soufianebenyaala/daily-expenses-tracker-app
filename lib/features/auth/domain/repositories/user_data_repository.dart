/// Per-user local data lifecycle around sign-in and sign-out.
abstract interface class UserDataRepository {
  /// Makes sure the user's profile and default Cash wallet exist on the
  /// server (idempotent) and caches them locally (T25).
  Future<void> initialize(String userId);

  /// Number of local changes not yet synced for [userId].
  Future<int> pendingChangeCount(String userId);

  /// Removes the user's cached records from this device (T24).
  Future<void> clearLocalData(String userId);
}
