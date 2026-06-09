import 'package:equatable/equatable.dart';

sealed class ProgressEffect extends Equatable {
  const ProgressEffect();

  @override
  List<Object?> get props => const [];
}

final class PageCompleted extends ProgressEffect {
  const PageCompleted(this.page);

  final int page;

  @override
  List<Object?> get props => [page];
}

final class PointBanked extends ProgressEffect {
  const PointBanked({required this.point, required this.wordsRead});

  final int point;
  final int wordsRead;

  @override
  List<Object?> get props => [point, wordsRead];
}

final class MilestoneReached extends ProgressEffect {
  const MilestoneReached({required this.index, required this.wordsRead});

  final int index;
  final int wordsRead;

  @override
  List<Object?> get props => [index, wordsRead];
}

final class BookCompleted extends ProgressEffect {
  const BookCompleted();
}
