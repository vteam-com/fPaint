/// Where the welcome over the empty canvas stands.
enum WelcomePhase {
  /// Not on screen: never started, or already gone.
  off,

  /// Painting itself, or inviting the user to draw.
  showing,

  /// Clearing because the user has started.
  leaving,
}
