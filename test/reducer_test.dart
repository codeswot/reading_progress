import 'package:reading_progress/reading_progress.dart';
import 'package:test/test.dart';

BookDensity densityOf(
  List<int> words, {
  Set<int> skip = const {},
  Genre genre = Genre.nonFiction,
}) => BookDensity(pageWords: words, skippablePages: skip, genre: genre);

ReadingState readPage(
  ReadingState state,
  ReadingDeps deps,
  int page,
  int baseMs,
) {
  var current = reduce(state, PageOpened(page: page, atMs: baseMs), deps).state;
  final words = deps.density.wordsAt(page);
  final expectedMs = (words / current.wpm * 60000).round();
  final target = (expectedMs * deps.config.k).ceil() + 3000;
  var t = baseMs;
  var engaged = 0;
  while (engaged < target) {
    t += 3000;
    engaged += 3000;
    current = reduce(
      current,
      Interaction(kind: InteractionKind.tap, atMs: t),
      deps,
    ).state;
  }
  return current;
}

void main() {
  group('WPM seed', () {
    test('genre-seeded from Brysbaert defaults', () {
      final fiction = ReadingState.initial(
        ReadingDeps(density: densityOf([100], genre: Genre.fiction)),
      );
      final nonFiction = ReadingState.initial(
        ReadingDeps(density: densityOf([100], genre: Genre.nonFiction)),
      );
      expect(fiction.wpm, 260);
      expect(nonFiction.wpm, 238);
    });

    test('unknown genre falls back to neutral seed', () {
      final unknown = ReadingState.initial(
        ReadingDeps(density: densityOf([100], genre: Genre.unknown)),
      );
      final defaulted = ReadingState.initial(
        ReadingDeps(density: const BookDensity(pageWords: [100])),
      );
      expect(unknown.wpm, 240);
      expect(defaulted.wpm, 240);
    });

    test('global average overrides the genre seed', () {
      final state = ReadingState.initial(
        ReadingDeps(density: densityOf([100], genre: Genre.unknown)),
        globalWpm: 312,
      );
      expect(state.wpm, 312);
    });
  });

  group('page completion', () {
    test(
      'completes when active dwell exceeds k * expected and forward exit',
      () {
        final deps = ReadingDeps(density: densityOf([238]));
        var state = ReadingState.initial(deps);
        state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
        for (var t = 3000; t <= 39000; t += 3000) {
          state = reduce(
            state,
            Interaction(kind: InteractionKind.tap, atMs: t),
            deps,
          ).state;
        }
        final out = reduce(
          state,
          PageExited(page: 0, direction: ExitDirection.forward, atMs: 39000),
          deps,
        );
        expect(out.state.completedPages.contains(0), isTrue);
        expect(out.state.wordsRead, 238);
        expect(out.effects.whereType<PageCompleted>(), isNotEmpty);
        expect(out.state.wpm, isNot(238));
      },
    );

    test('silent reading via ticks accrues engaged time with no taps', () {
      final deps = ReadingDeps(density: densityOf([238]));
      var state = ReadingState.initial(deps);
      state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
      for (var t = 10000; t <= 40000; t += 10000) {
        state = reduce(state, Tick(atMs: t), deps).state;
      }
      final out = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 40000),
        deps,
      );
      expect(out.state.completedPages.contains(0), isTrue);
      expect(out.state.sessionEngagedMs, 40000);
    });

    test('ticks past the idle cutoff credit nothing (walked away)', () {
      final deps = ReadingDeps(density: densityOf([238]));
      var state = ReadingState.initial(deps);
      state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
      state = reduce(state, Tick(atMs: 130000), deps).state;
      final out = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 130000),
        deps,
      );
      expect(out.state.completedPages, isEmpty);
      expect(out.state.sessionEngagedMs, 0);
    });

    test('a tick gap longer than maxStep is capped, not lost', () {
      final deps = ReadingDeps(density: densityOf([238]));
      var state = ReadingState.initial(deps);
      state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
      state = reduce(state, Tick(atMs: 50000), deps).state;
      expect(state.open!.engagedMs, 20000);
    });

    test('skim scrolling rejects completion', () {
      final deps = ReadingDeps(density: densityOf([10]));
      var state = ReadingState.initial(deps);
      state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
      for (var t = 1000; t <= 5000; t += 1000) {
        state = reduce(
          state,
          Interaction(
            kind: InteractionKind.scroll,
            atMs: t,
            scrollVelocity: 5000,
          ),
          deps,
        ).state;
      }
      final out = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 5000),
        deps,
      );
      expect(out.state.completedPages, isEmpty);
    });

    test('backward exit does not complete a non-last page', () {
      final deps = ReadingDeps(density: densityOf([238, 238]));
      var state = ReadingState.initial(deps);
      state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
      for (var t = 3000; t <= 39000; t += 3000) {
        state = reduce(
          state,
          Interaction(kind: InteractionKind.tap, atMs: t),
          deps,
        ).state;
      }
      final out = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.backward, atMs: 39000),
        deps,
      );
      expect(out.state.completedPages, isEmpty);
    });

    test('background pauses accrual', () {
      final deps = ReadingDeps(density: densityOf([238]));
      var state = ReadingState.initial(deps);
      state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
      state = reduce(
        state,
        Interaction(kind: InteractionKind.tap, atMs: 3000),
        deps,
      ).state;
      state = reduce(state, AppBackgrounded(atMs: 3000), deps).state;
      state = reduce(
        state,
        Interaction(kind: InteractionKind.tap, atMs: 600000),
        deps,
      ).state;
      final out = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 600000),
        deps,
      );
      expect(out.state.completedPages, isEmpty);
    });
  });

  group('points and milestones (word accumulation)', () {
    test('banks a point every wordUnitSize confident words', () {
      final deps = ReadingDeps(density: densityOf([300, 300]));
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      final out = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 100000),
        deps,
      );
      expect(out.state.pointsBanked, 1);
      expect(out.effects.whereType<PointBanked>().length, 1);
    });

    test('fires a milestone every 3 points and is non-blocking on skips', () {
      final deps = ReadingDeps(density: densityOf([300, 300, 300, 300]));
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      state = readPage(state, deps, 1, 100000);
      state = readPage(state, deps, 2, 200000);
      final out = reduce(
        state,
        PageExited(page: 2, direction: ExitDirection.forward, atMs: 300000),
        deps,
      );
      expect(out.state.wordsRead, 900);
      expect(out.state.milestonesReached, 1);
      expect(out.effects.whereType<MilestoneReached>().single.index, 0);
    });

    test('a single dense page can bank several points at once', () {
      final deps = ReadingDeps(density: densityOf([1000]));
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      final out = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 100000),
        deps,
      );
      expect(out.state.pointsBanked, 3);
      expect(out.effects.whereType<PointBanked>().length, 3);
      expect(out.state.milestonesReached, 1);
    });
  });

  group('calibration', () {
    test('isCalibrating until calibrationUnits points banked', () {
      final deps = ReadingDeps(density: densityOf([300, 300, 300, 300]));
      var state = ReadingState.initial(deps);
      expect(state.isCalibrating(deps.config), isTrue);
      state = readPage(state, deps, 0, 0);
      state = readPage(state, deps, 1, 100000);
      state = readPage(state, deps, 2, 200000);
      state = reduce(
        state,
        PageExited(page: 2, direction: ExitDirection.forward, atMs: 300000),
        deps,
      ).state;
      expect(state.pointsBanked, 3);
      expect(state.isCalibrating(deps.config), isFalse);
    });
  });

  group('revisits', () {
    test('partial dwell resumes after glancing ahead and returning', () {
      final deps = ReadingDeps(density: densityOf([238, 100]));
      var state = ReadingState.initial(deps);

      state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
      for (var t = 3000; t <= 18000; t += 3000) {
        state = reduce(
          state,
          Interaction(kind: InteractionKind.tap, atMs: t),
          deps,
        ).state;
      }

      state = reduce(state, PageOpened(page: 1, atMs: 18500), deps).state;
      expect(state.completedPages, isEmpty);
      expect(state.partials.containsKey(0), isTrue);
      expect(state.partials[0]!.engagedMs, 18000);

      state = reduce(state, PageOpened(page: 0, atMs: 20000), deps).state;
      expect(state.open!.engagedMs, 18000);

      for (var t = 23000; t <= 41000; t += 3000) {
        state = reduce(
          state,
          Interaction(kind: InteractionKind.tap, atMs: t),
          deps,
        ).state;
      }
      final out = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 41000),
        deps,
      );
      expect(out.state.completedPages.contains(0), isTrue);
    });

    test('reopening the same page is a no-op (no reset)', () {
      final deps = ReadingDeps(density: densityOf([238]));
      var state = ReadingState.initial(deps);
      state = reduce(state, PageOpened(page: 0, atMs: 0), deps).state;
      state = reduce(
        state,
        Interaction(kind: InteractionKind.tap, atMs: 3000),
        deps,
      ).state;
      state = reduce(state, PageOpened(page: 0, atMs: 3500), deps).state;
      expect(state.open!.engagedMs, 3000);
    });
  });

  group('book completion', () {
    test('completes only when all content pages read', () {
      final deps = ReadingDeps(density: densityOf([238, 238]));
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      state = readPage(state, deps, 1, 100000);
      final out = reduce(
        state,
        PageExited(page: 1, direction: ExitDirection.forward, atMs: 200000),
        deps,
      );
      expect(out.state.completedPages.length, 2);
      expect(out.effects.whereType<BookCompleted>(), isNotEmpty);
      expect(out.state.bookCompleted, isTrue);
      expect(out.state.progressByWords(deps.density), 1.0);
    });

    test('last content page completes on finish without a forward turn', () {
      final deps = ReadingDeps(density: densityOf([238, 238]));
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      state = readPage(state, deps, 1, 100000);
      final out = reduce(
        state,
        PageExited(page: 1, direction: ExitDirection.backward, atMs: 200000),
        deps,
      );
      expect(out.state.completedPages.contains(1), isTrue);
      expect(out.state.bookCompleted, isTrue);
      expect(out.state.progressByWords(deps.density), 1.0);
    });

    test('skippable page is excluded from book completion denominator', () {
      final deps = ReadingDeps(density: densityOf([238, 0, 238], skip: {1}));
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      state = readPage(state, deps, 2, 100000);
      final out = reduce(
        state,
        PageExited(page: 2, direction: ExitDirection.forward, atMs: 200000),
        deps,
      );
      expect(out.state.bookCompleted, isTrue);
    });
  });

  group('mark complete', () {
    test('jumps to terminal state with exact word total', () {
      final deps = ReadingDeps(density: densityOf([300, 300, 300, 300]));
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      state = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 100000),
        deps,
      ).state;
      state = reduce(state, PageOpened(page: 3, atMs: 100000), deps).state;

      final out = reduce(state, BookMarkedComplete(atMs: 101000), deps);

      expect(out.state.bookCompleted, isTrue);
      expect(out.state.wordsRead, deps.density.totalWords);
      expect(out.state.progressByWords(deps.density), 1.0);
      expect(out.state.completedPages, {0, 1, 2, 3});
      expect(out.state.visitedPages, containsAll({0, 1, 2, 3}));
      expect(out.state.open, isNull);
      expect(out.state.partials, isEmpty);
      expect(out.effects.whereType<BookCompleted>(), isNotEmpty);
    });

    test('catches up milestones and emits their effects', () {
      final deps = ReadingDeps(
        density: densityOf([300, 300, 300, 300]),
        config: const ProgressConfig(wordUnitSize: 300, milestoneThresholdUnits: 1),
      );
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      state = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 100000),
        deps,
      ).state;
      expect(state.milestonesReached, 1);

      final out = reduce(state, BookMarkedComplete(atMs: 101000), deps);

      expect(out.state.milestonesReached, 4);
      expect(out.effects.whereType<MilestoneReached>().length, 3);
      expect(out.effects.whereType<PointBanked>().length, 3);
      expect(
        out.effects.whereType<MilestoneReached>().every(
          (m) => m.wordsRead == deps.density.totalWords,
        ),
        isTrue,
      );
    });

    test('is a no-op when the book is already complete', () {
      final deps = ReadingDeps(density: densityOf([238]));
      var state = ReadingState.initial(deps);
      state = readPage(state, deps, 0, 0);
      state = reduce(
        state,
        PageExited(page: 0, direction: ExitDirection.forward, atMs: 100000),
        deps,
      ).state;
      expect(state.bookCompleted, isTrue);

      final out = reduce(state, BookMarkedComplete(atMs: 101000), deps);

      expect(out.state, state);
      expect(out.effects, isEmpty);
    });

    test('is a no-op for a book with no content', () {
      final deps = ReadingDeps(density: densityOf([0], skip: {0}));
      final state = ReadingState.initial(deps);

      final out = reduce(state, BookMarkedComplete(atMs: 1000), deps);

      expect(out.state.bookCompleted, isFalse);
      expect(out.effects, isEmpty);
    });
  });
}
