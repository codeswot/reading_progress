import 'package:equatable/equatable.dart';

/// A side-effect-free signal emitted by [reduce] when verified progress occurs.
///
/// The host reacts to these (persist, publish, surface a quiz) — the engine
/// itself performs no side effects.
sealed class ProgressEffect extends Equatable {
  /// Const base constructor.
  const ProgressEffect();

  @override
  List<Object?> get props => const [];
}

/// Emitted when a page passes the dwell gate and is counted as read.
final class PageCompleted extends ProgressEffect {
  /// Creates the effect for the completed [page].
  const PageCompleted(this.page);

  /// The page that was verified as read.
  final int page;

  @override
  List<Object?> get props => [page];
}

/// Emitted each time another `wordUnitSize` confident words are banked.
final class PointBanked extends ProgressEffect {
  /// Creates the effect for the [point] reached at [wordsRead].
  const PointBanked({required this.point, required this.wordsRead});

  /// The 1-based point number just banked.
  final int point;

  /// Total confident words read when this point was banked.
  final int wordsRead;

  @override
  List<Object?> get props => [point, wordsRead];
}

/// Emitted when enough points accumulate to reach the next milestone.
final class MilestoneReached extends ProgressEffect {
  /// Creates the effect for the 0-based milestone [index] at [wordsRead].
  const MilestoneReached({required this.index, required this.wordsRead});

  /// The 0-based index of the milestone reached.
  final int index;

  /// Total confident words read when this milestone was reached.
  final int wordsRead;

  @override
  List<Object?> get props => [index, wordsRead];
}

/// Emitted once when every content page has been read.
final class BookCompleted extends ProgressEffect {
  /// Creates the book-completed effect.
  const BookCompleted();
}
