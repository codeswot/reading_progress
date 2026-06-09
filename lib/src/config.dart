import 'package:equatable/equatable.dart';

class ProgressConfig extends Equatable {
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

  final int wordUnitSize;
  final int milestoneThresholdUnits;
  final int calibrationUnits;
  final int idleCutoffMs;
  final int maxStepMs;
  final double k;
  final double alpha;
  final double minWpm;
  final double maxWpm;
  final double fictionSeedWpm;
  final double nonFictionSeedWpm;
  final double neutralSeedWpm;
  final double skimVelocity;
  final double skimRatio;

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
