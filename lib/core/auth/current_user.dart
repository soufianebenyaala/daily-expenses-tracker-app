/// Read access to the signed-in user's id, without depending on Supabase.
/// Repositories use it to scope local data to that user.
abstract interface class CurrentUser {
  /// Null when signed out.
  String? get id;
}

/// Simple holder updated by the auth layer (T23) when the session changes.
class SessionUser implements CurrentUser {
  SessionUser([this.id]);

  @override
  String? id;
}
