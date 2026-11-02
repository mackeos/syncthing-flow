/// Pure decision logic for Settings › Security — GUI access credentials
/// (v1.13.0). Kept dependency-free so unit tests can pin the rules without
/// widgets or the engine.
///
/// The form's contract (matches the engine's PATCH semantics, verified
/// 16/16 against the real binary — scripts/verify_gui_credentials_v1130.sh):
///   * protection OFF  -> username + password + confirm are all required;
///   * protection ON   -> username required; password optional, and a blank
///     password means "keep the current one" (the PATCH omits the password
///     key, so the engine keeps the stored bcrypt hash);
///   * a typed password must match its confirmation.
library;

enum GuiSaveIssue { none, userRequired, passwordRequired, confirmMismatch }

GuiSaveIssue guiCredentialSaveIssue({
  required bool authEnabled,
  required String user,
  required String password,
  required String confirm,
}) {
  if (user.trim().isEmpty) return GuiSaveIssue.userRequired;
  // When protection is off there is nothing to "keep" — a password must be
  // typed. When it is on, blank means keep.
  final passwordRequired = password.isNotEmpty || !authEnabled;
  if (passwordRequired && password.isEmpty) {
    return GuiSaveIssue.passwordRequired;
  }
  if (password.isNotEmpty && password != confirm) {
    return GuiSaveIssue.confirmMismatch;
  }
  return GuiSaveIssue.none;
}

/// Whether the Save action will transmit a password (plaintext, once, to be
/// hashed by the engine) or only the username. Used by the UI to decide
/// whether the confirm field must be visible.
bool guiSaveSendsPassword({
  required bool authEnabled,
  required String password,
}) {
  return password.isNotEmpty || !authEnabled;
}
