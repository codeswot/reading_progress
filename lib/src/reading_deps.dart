import 'config.dart';
import 'density.dart';
import 'strategies.dart';

/// The fixed inputs for a reading session: the book, the [ProgressConfig], and
/// the algorithm strategies. Pass this to [ReadingState.initial] and [reduce].
class ReadingDeps {
  /// Creates the dependencies for [density].
  ///
  /// Strategies default to the built-in implementations configured from
  /// [config]; pass [speed], [engagement], or [completion] to override.
  ReadingDeps({
    required this.density,
    this.config = const ProgressConfig(),
    ReadingSpeedModel? speed,
    EngagementPolicy? engagement,
    CompletionPolicy? completion,
  }) : speed =
           speed ??
           EmaSpeedModel(
             alpha: config.alpha,
             minWpm: config.minWpm,
             maxWpm: config.maxWpm,
             fictionSeedWpm: config.fictionSeedWpm,
             nonFictionSeedWpm: config.nonFictionSeedWpm,
             neutralSeedWpm: config.neutralSeedWpm,
           ),
       engagement =
           engagement ?? StepEngagementPolicy(maxStepMs: config.maxStepMs),
       completion = completion ?? ThresholdCompletionPolicy(k: config.k);

  /// The book's word layout.
  final BookDensity density;

  /// Tunable thresholds.
  final ProgressConfig config;

  /// Reading-speed model.
  final ReadingSpeedModel speed;

  /// Engaged-time accrual policy.
  final EngagementPolicy engagement;

  /// Page-completion policy.
  final CompletionPolicy completion;
}
