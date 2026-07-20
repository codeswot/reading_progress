import 'effects.dart';
import 'events.dart';
import 'reading_deps.dart';
import 'reading_state.dart';

/// The result of [reduce]: the next [ReadingState] and any [ProgressEffect]s
/// produced by this event.
typedef ProgressOutput = ({ReadingState state, List<ProgressEffect> effects});

/// Folds a single [event] into [state] using [deps], returning the next state
/// and any effects (points, milestones, completion). A [BookMarkedComplete]
/// event jumps straight to the terminal state, catching up points and
/// milestones and emitting [BookCompleted].
///
/// Pure and deterministic — no side effects, no clock. The host applies the
/// returned state and reacts to the effects.
ProgressOutput reduce(
  ReadingState state,
  ReadingEvent event,
  ReadingDeps deps,
) {
  return switch (event) {
    PageOpened() => _onPageOpened(state, event, deps),
    Interaction() => _onInteraction(state, event, deps),
    Tick() => _onTick(state, event, deps),
    PageExited() => _onPageExited(state, event, deps),
    BookMarkedComplete() => _onBookMarkedComplete(state, deps),
    AppBackgrounded() => _onPause(state),
    ScreenOff() => _onPause(state),
  };
}

ProgressOutput _onBookMarkedComplete(ReadingState state, ReadingDeps deps) {
  if (state.bookCompleted) {
    return (state: state, effects: const <ProgressEffect>[]);
  }
  final content = deps.density.contentPages;
  final wordsRead = deps.density.totalWords;
  if (content.isEmpty || wordsRead <= 0) {
    return (state: state, effects: const <ProgressEffect>[]);
  }

  final unit = deps.config.wordUnitSize;
  final threshold = deps.config.milestoneThresholdWords;
  final newPoints = unit > 0
      ? (wordsRead ~/ unit).clamp(state.pointsBanked, 1 << 31)
      : state.pointsBanked;
  final newMilestones = threshold > 0
      ? (wordsRead ~/ threshold).clamp(state.milestonesReached, 1 << 31)
      : state.milestonesReached;

  final effects = <ProgressEffect>[];
  for (var point = state.pointsBanked + 1; point <= newPoints; point++) {
    effects.add(PointBanked(point: point, wordsRead: wordsRead));
  }
  for (var index = state.milestonesReached; index < newMilestones; index++) {
    effects.add(MilestoneReached(index: index, wordsRead: wordsRead));
  }
  effects.add(const BookCompleted());

  return (
    state: state.copyWith(
      open: null,
      partials: const {},
      completedPages: {...state.completedPages, ...content},
      visitedPages: {...state.visitedPages, ...content},
      wordsRead: wordsRead,
      pointsBanked: newPoints,
      milestonesReached: newMilestones,
      bookCompleted: true,
    ),
    effects: effects,
  );
}

ProgressOutput _onPause(ReadingState state) {
  final open = state.open;
  if (open == null) return (state: state, effects: const <ProgressEffect>[]);
  return (
    state: state.copyWith(open: open.copyWith(lastEventAt: null)),
    effects: const <ProgressEffect>[],
  );
}

({OpenPage open, int credited}) _accrue(
  OpenPage open,
  int atMs,
  ReadingDeps deps, {
  required bool arm,
  bool isScroll = false,
  double velocity = 0,
}) {
  final armAt = open.lastArmAt;
  final armed = armAt != null && (atMs - armAt) <= deps.config.idleCutoffMs;
  final gap = open.lastEventAt == null ? 0 : atMs - open.lastEventAt!;
  final credited = armed ? deps.engagement.engagedIncrement(gap) : 0;
  final isSkim = isScroll && velocity >= deps.config.skimVelocity;

  return (
    open: open.copyWith(
      engagedMs: open.engagedMs + credited,
      lastEventAt: atMs,
      lastArmAt: arm ? atMs : open.lastArmAt,
      scrollSamples: open.scrollSamples + (isScroll ? 1 : 0),
      skimSamples: open.skimSamples + (isSkim ? 1 : 0),
    ),
    credited: credited,
  );
}

ProgressOutput _onInteraction(
  ReadingState state,
  Interaction event,
  ReadingDeps deps,
) {
  final open = state.open;
  if (open == null) return (state: state, effects: const <ProgressEffect>[]);

  final result = _accrue(
    open,
    event.atMs,
    deps,
    arm: true,
    isScroll: event.kind == InteractionKind.scroll,
    velocity: event.scrollVelocity,
  );

  return (
    state: state.copyWith(
      open: result.open,
      sessionEngagedMs: state.sessionEngagedMs + result.credited,
    ),
    effects: const <ProgressEffect>[],
  );
}

ProgressOutput _onTick(ReadingState state, Tick event, ReadingDeps deps) {
  final open = state.open;
  if (open == null) return (state: state, effects: const <ProgressEffect>[]);

  final result = _accrue(open, event.atMs, deps, arm: false);

  return (
    state: state.copyWith(
      open: result.open,
      sessionEngagedMs: state.sessionEngagedMs + result.credited,
    ),
    effects: const <ProgressEffect>[],
  );
}

ProgressOutput _onPageOpened(
  ReadingState state,
  PageOpened event,
  ReadingDeps deps,
) {
  var current = state;
  final effects = <ProgressEffect>[];

  final open = current.open;
  if (open != null && open.page == event.page) {
    return (state: current, effects: effects);
  }

  if (open != null) {
    final direction = event.page > open.page
        ? ExitDirection.forward
        : ExitDirection.backward;
    final finalized = _finalize(current, direction, deps);
    current = finalized.state;
    effects.addAll(finalized.effects);
  }

  final restored = current.partials[event.page];

  current = current.copyWith(
    currentPage: event.page,
    visitedPages: {...current.visitedPages, event.page},
    open: OpenPage(
      page: event.page,
      engagedMs: restored?.engagedMs ?? 0,
      lastEventAt: event.atMs,
      lastArmAt: event.atMs,
      scrollSamples: restored?.scrollSamples ?? 0,
      skimSamples: restored?.skimSamples ?? 0,
    ),
  );

  return (state: current, effects: effects);
}

ProgressOutput _onPageExited(
  ReadingState state,
  PageExited event,
  ReadingDeps deps,
) {
  if (state.open == null) {
    return (state: state, effects: const <ProgressEffect>[]);
  }
  return _finalize(state, event.direction, deps);
}

ProgressOutput _finalize(
  ReadingState state,
  ExitDirection direction,
  ReadingDeps deps,
) {
  final open = state.open;
  if (open == null) return (state: state, effects: const <ProgressEffect>[]);

  final alreadyDone = state.completedPages.contains(open.page);
  final words = deps.density.wordsAt(open.page);
  final expectedMs = state.wpm > 0 ? ((words / state.wpm) * 60000).round() : 0;
  final skim =
      open.scrollSamples > 0 &&
      (open.skimSamples / open.scrollSamples) >= deps.config.skimRatio;
  final content = deps.density.contentPages;
  final isLastContent = content.isNotEmpty && open.page >= content.last;
  final advanced = direction == ExitDirection.forward || isLastContent;

  final complete =
      !alreadyDone &&
      deps.completion.isComplete(
        engagedMs: open.engagedMs,
        expectedMs: expectedMs,
        forwardExit: advanced,
        skim: skim,
      );

  final effects = <ProgressEffect>[];
  final partials = {...state.partials};

  if (complete) {
    partials.remove(open.page);
    final wordsRead = state.wordsRead + words;
    final wpm = deps.speed.update(state.wpm, words, open.engagedMs);

    final unit = deps.config.wordUnitSize;
    final threshold = deps.config.milestoneThresholdWords;
    final newPoints = unit > 0 ? wordsRead ~/ unit : state.pointsBanked;
    final newMilestones = threshold > 0
        ? wordsRead ~/ threshold
        : state.milestonesReached;

    var next = state.copyWith(
      open: null,
      partials: partials,
      completedPages: {...state.completedPages, open.page},
      wordsRead: wordsRead,
      pointsBanked: newPoints,
      milestonesReached: newMilestones,
      wpm: wpm,
    );
    effects.add(PageCompleted(open.page));

    for (var point = state.pointsBanked + 1; point <= newPoints; point++) {
      effects.add(PointBanked(point: point, wordsRead: wordsRead));
    }
    for (var index = state.milestonesReached; index < newMilestones; index++) {
      effects.add(MilestoneReached(index: index, wordsRead: wordsRead));
    }

    final booked = _checkBook(next, deps);
    next = booked.state;
    effects.addAll(booked.effects);

    return (state: next, effects: effects);
  }

  if (!alreadyDone) {
    partials[open.page] = PagePartial(
      engagedMs: open.engagedMs,
      scrollSamples: open.scrollSamples,
      skimSamples: open.skimSamples,
    );
  }

  return (
    state: state.copyWith(open: null, partials: partials),
    effects: effects,
  );
}

ProgressOutput _checkBook(ReadingState state, ReadingDeps deps) {
  if (state.bookCompleted) {
    return (state: state, effects: const <ProgressEffect>[]);
  }
  final content = deps.density.contentPages;
  if (content.isEmpty) {
    return (state: state, effects: const <ProgressEffect>[]);
  }
  final done = content.every(state.completedPages.contains);
  if (!done) return (state: state, effects: const <ProgressEffect>[]);

  return (
    state: state.copyWith(bookCompleted: true),
    effects: const <ProgressEffect>[BookCompleted()],
  );
}
