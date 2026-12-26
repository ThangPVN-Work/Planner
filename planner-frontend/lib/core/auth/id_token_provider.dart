abstract interface class IdTokenProvider {
  Future<String?> getToken({bool forceRefresh = false});
}
