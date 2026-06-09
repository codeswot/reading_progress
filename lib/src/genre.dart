/// The literary category of a book, used to seed an initial reading speed.
///
/// Reading speed is calibrated per book over time; the genre only chooses the
/// cold-start seed. Use [Genre.unknown] when the category is not known.
enum Genre {
  /// Narrative fiction. Seeds a slightly faster reading speed.
  fiction,

  /// Non-fiction / informational text. Seeds a slightly slower reading speed.
  nonFiction,

  /// Category unknown — seeds a neutral reading speed.
  unknown,
}
