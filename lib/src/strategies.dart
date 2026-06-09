import 'genre.dart';

abstract interface class ReadingSpeedModel {
  double seed(Genre genre);
  double update(double current, int words, int engagedMs);
}

abstract interface class EngagementPolicy {
  int engagedIncrement(int gapMs);
}

abstract interface class CompletionPolicy {
  bool isComplete({
    required int engagedMs,
    required int expectedMs,
    required bool forwardExit,
    required bool skim,
  });
}

class EmaSpeedModel implements ReadingSpeedModel {
  const EmaSpeedModel({
    this.alpha = 0.2,
    this.minWpm = 100,
    this.maxWpm = 700,
    this.fictionSeedWpm = 260,
    this.nonFictionSeedWpm = 238,
    this.neutralSeedWpm = 240,
  });

  final double alpha;
  final double minWpm;
  final double maxWpm;
  final double fictionSeedWpm;
  final double nonFictionSeedWpm;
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

class StepEngagementPolicy implements EngagementPolicy {
  const StepEngagementPolicy({this.maxStepMs = 20000});

  final int maxStepMs;

  @override
  int engagedIncrement(int gapMs) {
    if (gapMs <= 0) return 0;
    return gapMs < maxStepMs ? gapMs : maxStepMs;
  }
}

class ThresholdCompletionPolicy implements CompletionPolicy {
  const ThresholdCompletionPolicy({this.k = 0.6});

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
