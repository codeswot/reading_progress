import 'package:equatable/equatable.dart';

import 'genre.dart';

/// The pre-computed word layout of a book — the engine's read-only view of it.
///
/// Supplied by the host (e.g. from a one-time text extraction pass). Progress
/// is measured against [pageWords]; [skippablePages] are excluded from the
/// book-completion denominator.
class BookDensity extends Equatable {
  /// Creates a density map from per-page word counts.
  const BookDensity({
    required this.pageWords,
    this.skippablePages = const {},
    this.genre = Genre.unknown,
  });

  /// Word count of each page, indexed by page number.
  final List<int> pageWords;

  /// Pages that do not count toward completion (cover, TOC, blanks, images).
  final Set<int> skippablePages;

  /// The book's category, used only to seed the initial reading speed.
  final Genre genre;

  /// Total number of pages.
  int get pageCount => pageWords.length;

  /// Total word count across every page.
  int get totalWords => pageWords.fold(0, (sum, words) => sum + words);

  /// Word count of [page], or `0` if the index is out of range.
  int wordsAt(int page) =>
      (page >= 0 && page < pageWords.length) ? pageWords[page] : 0;

  /// Whether [page] is a real content page (in range and not skippable).
  bool isContent(int page) =>
      page >= 0 && page < pageWords.length && !skippablePages.contains(page);

  /// The indices of all content (non-skippable) pages, in order.
  List<int> get contentPages => [
    for (var page = 0; page < pageWords.length; page++)
      if (isContent(page)) page,
  ];

  @override
  List<Object?> get props => [pageWords, skippablePages, genre];
}
