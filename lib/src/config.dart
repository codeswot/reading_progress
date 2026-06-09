import 'package:equatable/equatable.dart';

/// Tunable thresholds for the engine. The host owns these values — nothing is
/// hardcoded in the reducer; the defaults are only a zero-config starting point.
class ProgressConfig extends Equatable {
  /// Creates a config; every field has a sensible default a host may override.
  const ProgressConfig({
    this.wordUnitSize = 300,
    this.milestoneThresholdUnits = 3,
    this.calibrationUnits = 3,
    this.idleCutoffMs = 120000,
    this.maxStepMs = 20000,
    this.k = 0.6,
    this.alpha = 0.2,
    this.minWpm = 100,
    this.maxWpm = 700,
    this.fictionSeedWpm = 260,
    this.nonFictionSeedWpm = 238,
    this.neutralSeedWpm = 240,
    this.skimVelocity = 2000,
    this.skimRatio = 0.5,
  });

  /// Confident words per banked point.
  final int wordUnitSize;

  /// Points required to reach one milestone.
  final int milestoneThresholdUnits;

  /// Points to bank before reading speed is considered calibrated.
  final int calibrationUnits;

  /// Max time since the last arm (page-open/interaction) for which heartbeat
  /// ticks still credit engaged time. Beyond this the reader is treated as away.
  final int idleCutoffMs;

  /// Cap on the engaged time credited by a single event gap.
  final int maxStepMs;

  /// Fraction of expected read time of engaged dwell required to complete a page.
  final double k;

  /// EMA smoothing factor for reading-speed calibration.
  final double alpha;

  /// Lower clamp on an observed reading-speed sample.
  final double minWpm;

  /// Upper clamp on an observed reading-speed sample.
  final double maxWpm;

  /// Cold-start reading speed for [Genre.fiction].
  final double fictionSeedWpm;

  /// Cold-start reading speed for [Genre.nonFiction].
  final double nonFictionSeedWpm;

  /// Cold-start reading speed for [Genre.unknown].
  final double neutralSeedWpm;

  /// Scroll velocity at or above which a scroll counts as a skim sample.
  final double skimVelocity;

  /// Fraction of scroll samples that must be skims to flag a page as skimmed.
  final double skimRatio;

  /// Confident words per milestone (`wordUnitSize * milestoneThresholdUnits`).
  int get milestoneThresholdWords => wordUnitSize * milestoneThresholdUnits;

  @override
  List<Object?> get props => [
    wordUnitSize,
    milestoneThresholdUnits,
    calibrationUnits,
    idleCutoffMs,
    maxStepMs,
    k,
    alpha,
    minWpm,
    maxWpm,
    fictionSeedWpm,
    nonFictionSeedWpm,
    neutralSeedWpm,
    skimVelocity,
    skimRatio,
  ];
}
