/// What a check for a newer fPaint release found.
enum AppUpdateCheck {
  /// The running build is the latest release.
  upToDate,

  /// A newer release can be installed.
  updateAvailable,

  /// The latest release could not be read, offline for example.
  failed,
}
