/// One end of the ruler, where a grip turns it around the other end.
enum RulerEnd {
  /// The end the ruler's angle points away from.
  start,

  /// The end the ruler's angle points toward.
  end;

  /// The end across the ruler from this one.
  RulerEnd get opposite => this == start ? end : start;
}
