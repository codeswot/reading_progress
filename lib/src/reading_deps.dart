import 'config.dart';
import 'density.dart';
import 'strategies.dart';

class ReadingDeps {
  ReadingDeps({
    required this.density,
    this.config = const ProgressConfig(),
    ReadingSpeedModel? speed,
    EngagementPolicy? engagement,
    CompletionPolicy? completion,
  })  : speed = speed ??
            EmaSpeedModel(
              alpha: config.alpha,
              minWpm: config.minWpm,
              maxWpm: config.maxWpm,
              fictionSeedWpm: config.fictionSeedWpm,
              nonFictionSeedWpm: config.nonFictionSeedWpm,
              neutralSeedWpm: config.neutralSeedWpm,
            ),
        engagement = engagement ??
            StepEngagementPolicy(maxStepMs: config.maxStepMs),
        completion = completion ?? ThresholdCompletionPolicy(k: config.k);

  final BookDensity density;
  final ProgressConfig config;
  final ReadingSpeedModel speed;
  final EngagementPolicy engagement;
  final CompletionPolicy completion;
}
