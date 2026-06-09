import 'package:equatable/equatable.dart';

import 'genre.dart';

class BookDensity extends Equatable {
  const BookDensity({
    required this.pageWords,
    this.skippablePages = const {},
    this.genre = Genre.unknown,
  });

  final List<int> pageWords;
  final Set<int> skippablePages;
  final Genre genre;

  int get pageCount => pageWords.length;

  int get totalWords => pageWords.fold(0, (sum, words) => sum + words);

  int wordsAt(int page) =>
      (page >= 0 && page < pageWords.length) ? pageWords[page] : 0;

  bool isContent(int page) =>
      page >= 0 && page < pageWords.length && !skippablePages.contains(page);

  List<int> get contentPages => [
        for (var page = 0; page < pageWords.length; page++)
          if (isContent(page)) page,
      ];

  @override
  List<Object?> get props => [pageWords, skippablePages, genre];
}
