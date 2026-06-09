/// A pure Dart engine for verified reading progress.
///
/// Feed [reduce] a stream of [ReadingEvent]s and a [BookDensity]; it folds them
/// into an immutable [ReadingState] and emits [ProgressEffect]s — points,
/// milestones, and book completion — counted in confident words actually read.
///
/// The engine has no Flutter, I/O, or clock dependency: timestamps ride on the
/// events, so it is deterministic and replayable. Behaviour is tuned through
/// [ProgressConfig] and the swappable [ReadingSpeedModel], [EngagementPolicy],
/// and [CompletionPolicy] strategies.
library;

export 'src/config.dart';
export 'src/density.dart';
export 'src/effects.dart';
export 'src/events.dart';
export 'src/genre.dart';
export 'src/reading_deps.dart';
export 'src/reading_state.dart';
export 'src/reducer.dart';
export 'src/strategies.dart';
