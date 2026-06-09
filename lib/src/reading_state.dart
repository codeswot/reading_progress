import 'package:equatable/equatable.dart';

import 'config.dart';
import 'density.dart';
import 'reading_deps.dart';

const Object _undefined = Object();

/// Live tracking state for the page currently on screen. Transient — moved to
/// [ReadingState.partials] (incomplete) or cleared (complete) on finalize.
class OpenPage extends Equatable {
  /// Creates the open-page tracker.
  const OpenPage({
    required this.page,
    required this.engagedMs,
    required this.lastEventAt,
    required this.lastArmAt,
    required this.scrollSamples,
    required this.skimSamples,
  });

  /// The page being tracked.
  final int page;

  /// Engaged (active) milliseconds accrued so far, across revisits.
  final int engagedMs;

  /// Timestamp of the last event on this page, or `null` while paused.
  final int? lastEventAt;

  /// Timestamp of the last arming event (page-open/interaction) — presence is
  /// considered live within `idleCutoffMs` of this.
  final int? lastArmAt;

  /// Number of scroll samples seen on this page.
  final int scrollSamples;

  /// Number of scroll samples that were fast enough to count as skimming.
  final int skimSamples;

  /// Returns a copy with the given fields replaced.
  OpenPage copyWith({
    int? engagedMs,
    Object? lastEventAt = _undefined,
    Object? lastArmAt = _undefined,
    int? scrollSamples,
    int? skimSamples,
  }) {
    return OpenPage(
      page: page,
      engagedMs: engagedMs ?? this.engagedMs,
      lastEventAt: lastEventAt == _undefined
          ? this.lastEventAt
          : lastEventAt as int?,
      lastArmAt: lastArmAt == _undefined ? this.lastArmAt : lastArmAt as int?,
      scrollSamples: scrollSamples ?? this.scrollSamples,
      skimSamples: skimSamples ?? this.skimSamples,
    );
  }

  @override
  List<Object?> get props => [
    page,
    engagedMs,
    lastEventAt,
    lastArmAt,
    scrollSamples,
    skimSamples,
  ];
}

/// Saved dwell for an incomplete page, so revisiting resumes where it left off.
class PagePartial extends Equatable {
  /// Creates a partial snapshot.
  const PagePartial({
    required this.engagedMs,
    required this.scrollSamples,
    required this.skimSamples,
  });

  /// Engaged milliseconds accrued before the page was left.
  final int engagedMs;

  /// Scroll samples accrued before the page was left.
  final int scrollSamples;

  /// Skim samples accrued before the page was left.
  final int skimSamples;

  @override
  List<Object?> get props => [engagedMs, scrollSamples, skimSamples];
}

/// The immutable progress snapshot for one book. Produced by
/// [ReadingState.initial] and advanced by [reduce]; JSON-friendly for
/// persistence and replay.
class ReadingState extends Equatable {
  /// Creates a state with all fields explicit (usually via [copyWith]).
  const ReadingState({
    required this.wpm,
    required this.completedPages,
    required this.visitedPages,
    required this.partials,
    required this.wordsRead,
    required this.pointsBanked,
    required this.milestonesReached,
    required this.sessionEngagedMs,
    required this.currentPage,
    required this.bookCompleted,
    required this.open,
  });

  /// Current calibrated reading speed (words per minute).
  final double wpm;

  /// Pages verified as read.
  final Set<int> completedPages;

  /// Pages that have been opened at least once.
  final Set<int> visitedPages;

  /// Stashed dwell for incomplete pages, keyed by page index.
  final Map<int, PagePartial> partials;

  /// Total confident words read.
  final int wordsRead;

  /// Total points banked (`wordsRead ~/ wordUnitSize`).
  final int pointsBanked;

  /// Total milestones reached.
  final int milestonesReached;

  /// Total engaged time across this session (revisits not double-counted).
  final int sessionEngagedMs;

  /// The page currently on screen, or `null` before the first open.
  final int? currentPage;

  /// Whether every content page has been read.
  final bool bookCompleted;

  /// Live tracking for the open page, or `null` when none is open.
  final OpenPage? open;

  /// Creates the starting state for [deps]. Seeds [wpm] from [globalWpm] when
  /// given, otherwise from the book's genre.
  factory ReadingState.initial(ReadingDeps deps, {double? globalWpm}) {
    return ReadingState(
      wpm: globalWpm ?? deps.speed.seed(deps.density.genre),
      completedPages: const {},
      visitedPages: const {},
      partials: const {},
      wordsRead: 0,
      pointsBanked: 0,
      milestonesReached: 0,
      sessionEngagedMs: 0,
      currentPage: null,
      bookCompleted: false,
      open: null,
    );
  }

  /// Fraction of the book read by words, in `0.0`–`1.0`.
  double progressByWords(BookDensity density) {
    final total = density.totalWords;
    if (total <= 0) return 0;
    return wordsRead / total;
  }

  /// Whether reading speed is still calibrating (fewer than
  /// [ProgressConfig.calibrationUnits] points banked).
  bool isCalibrating(ProgressConfig config) =>
      pointsBanked < config.calibrationUnits;

  /// Total number of milestones the book contains under [config].
  int totalMilestones(BookDensity density, ProgressConfig config) {
    final threshold = config.milestoneThresholdWords;
    if (threshold <= 0) return 0;
    return (density.totalWords + threshold - 1) ~/ threshold;
  }

  /// Returns a copy with the given fields replaced.
  ReadingState copyWith({
    double? wpm,
    Set<int>? completedPages,
    Set<int>? visitedPages,
    Map<int, PagePartial>? partials,
    int? wordsRead,
    int? pointsBanked,
    int? milestonesReached,
    int? sessionEngagedMs,
    Object? currentPage = _undefined,
    bool? bookCompleted,
    Object? open = _undefined,
  }) {
    return ReadingState(
      wpm: wpm ?? this.wpm,
      completedPages: completedPages ?? this.completedPages,
      visitedPages: visitedPages ?? this.visitedPages,
      partials: partials ?? this.partials,
      wordsRead: wordsRead ?? this.wordsRead,
      pointsBanked: pointsBanked ?? this.pointsBanked,
      milestonesReached: milestonesReached ?? this.milestonesReached,
      sessionEngagedMs: sessionEngagedMs ?? this.sessionEngagedMs,
      currentPage: currentPage == _undefined
          ? this.currentPage
          : currentPage as int?,
      bookCompleted: bookCompleted ?? this.bookCompleted,
      open: open == _undefined ? this.open : open as OpenPage?,
    );
  }

  @override
  List<Object?> get props => [
    wpm,
    completedPages,
    visitedPages,
    partials,
    wordsRead,
    pointsBanked,
    milestonesReached,
    sessionEngagedMs,
    currentPage,
    bookCompleted,
    open,
  ];
}
