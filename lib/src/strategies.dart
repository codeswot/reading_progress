import 'genre.dart';

/// Estimates and calibrates the reader's words-per-minute.
abstract interface class ReadingSpeedModel {
  /// Cold-start speed for a book of [genre], before any calibration.
  double seed(Genre genre);

  /// Returns the new speed after observing [words] read in [engagedMs].
  double update(double current, int words, int engagedMs);
}

/// Decides how much engaged time a single event gap contributes.
abstract interface class EngagementPolicy {
  /// Engaged milliseconds credited for an inter-event gap of [gapMs].
  int engagedIncrement(int gapMs);
}

/// Decides whether a page counts as read when it is finalized.
abstract interface class CompletionPolicy {
  /// Whether a page completes given accrued [engagedMs] vs [expectedMs], whether
  /// the reader [forwardExit]ed (or finished the book), and the [skim] flag.
  bool isComplete({
    required int engagedMs,
    required int expectedMs,
    required bool forwardExit,
    required bool skim,
  });
}

/// Default [ReadingSpeedModel]: genre-seeded exponential moving average with
/// outlier clamping. Seeds follow the Brysbaert (2019) reading-rate study.
class EmaSpeedModel implements ReadingSpeedModel {
  /// Creates the model with smoothing [alpha], clamp bounds, and genre seeds.
  const EmaSpeedModel({
    this.alpha = 0.2,
    this.minWpm = 100,
    this.maxWpm = 700,
    this.fictionSeedWpm = 260,
    this.nonFictionSeedWpm = 238,
    this.neutralSeedWpm = 240,
  });

  /// EMA smoothing factor (0–1); higher adapts faster.
  final double alpha;

  /// Lower clamp on an observed sample.
  final double minWpm;

  /// Upper clamp on an observed sample.
  final double maxWpm;

  /// Seed for [Genre.fiction].
  final double fictionSeedWpm;

  /// Seed for [Genre.nonFiction].
  final double nonFictionSeedWpm;

  /// Seed for [Genre.unknown].
  final double neutralSeedWpm;

  @override
  double seed(Genre genre) => switch (genre) {
    Genre.fiction => fictionSeedWpm,
    Genre.nonFiction => nonFictionSeedWpm,
    Genre.unknown => neutralSeedWpm,
  };

  @override
  double update(double current, int words, int engagedMs) {
    if (engagedMs <= 0 || words <= 0) return current;
    final minutes = engagedMs / 60000.0;
    final observed = (words / minutes).clamp(minWpm, maxWpm);
    return alpha * observed + (1 - alpha) * current;
  }
}

/// Default [EngagementPolicy]: credits the full gap up to [maxStepMs], so a
/// missed heartbeat is capped rather than over-counted.
class StepEngagementPolicy implements EngagementPolicy {
  /// Creates the policy with a per-step cap of [maxStepMs].
  const StepEngagementPolicy({this.maxStepMs = 20000});

  /// Maximum engaged time credited for one event gap.
  final int maxStepMs;

  @override
  int engagedIncrement(int gapMs) {
    if (gapMs <= 0) return 0;
    return gapMs < maxStepMs ? gapMs : maxStepMs;
  }
}

/// Default [CompletionPolicy]: complete when engaged dwell reaches [k] times the
/// expected read time, the reader advanced, and the page was not skimmed.
class ThresholdCompletionPolicy implements CompletionPolicy {
  /// Creates the policy requiring engaged dwell ≥ [k] × expected.
  const ThresholdCompletionPolicy({this.k = 0.6});

  /// Fraction of expected read time required.
  final double k;

  @override
  bool isComplete({
    required int engagedMs,
    required int expectedMs,
    required bool forwardExit,
    required bool skim,
  }) {
    if (!forwardExit || skim) return false;
    if (expectedMs <= 0) return true;
    return engagedMs >= k * expectedMs;
  }
}
