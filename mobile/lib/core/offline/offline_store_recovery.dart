// Audit MOB-02 (RA-MO-345): when the encrypted offline store can never be
// read again, the app starts over on that phone instead of failing on every
// launch. The two decisions, apart from the plugin so they are tested
// anywhere.

/// The database file is there but the key it was written under is not (an
/// app restored without its keystore, a reset keystore): a new key cannot
/// open it.
bool offlineStoreOrphaned({required bool keyExisted, required bool fileExists}) =>
    !keyExisted && fileExists;

/// The open failed because the file cannot be read with the key the phone
/// holds (SQLCipher's «file is not a database», SQLITE_NOTADB). Any other
/// failure (a full disk, a locked file) is not this, and is not reset.
bool offlineStoreUnreadable(Object error) {
  final text = error.toString().toLowerCase();
  return text.contains('file is not a database') ||
      text.contains('sqlite_notadb');
}
