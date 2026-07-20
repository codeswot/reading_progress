import 'package:equatable/equatable.dart';

/// The kind of a reader [Interaction].
enum InteractionKind {
  /// A scroll gesture; carries a velocity used for skim detection.
  scroll,

  /// A tap or other discrete touch.
  tap,

  /// Any other interaction that signals presence.
  other,
}

/// The direction the reader left a page, used by the completion gate.
enum ExitDirection {
  /// Moved on to a later page (the normal "finished this page" signal).
  forward,

  /// Went back to an earlier page.
  backward,

  /// Jumped non-linearly (e.g. via a table of contents).
  jump,
}

/// A reading signal fed into [reduce]. Carries its own timestamp [atMs]
/// (milliseconds, monotonic) so the engine needs no clock.
sealed class ReadingEvent extends Equatable {
  /// Const base constructor stamping the event at [atMs].
  const ReadingEvent(this.atMs);

  /// Event time in milliseconds (any monotonic source).
  final int atMs;

  @override
  List<Object?> get props => [atMs];
}

/// The reader opened [page]. Arms presence and starts (or resumes) tracking.
final class PageOpened extends ReadingEvent {
  /// Creates a page-open event for [page] at [atMs].
  const PageOpened({required this.page, required int atMs}) : super(atMs);

  /// The page now on screen.
  final int page;

  @override
  List<Object?> get props => [atMs, page];
}

/// A tap or scroll. Credits engaged time and re-arms presence.
final class Interaction extends ReadingEvent {
  /// Creates an interaction of [kind] at [atMs], optionally with
  /// [scrollVelocity] for scrolls.
  const Interaction({
    required this.kind,
    required int atMs,
    this.scrollVelocity = 0,
  }) : super(atMs);

  /// What kind of interaction this is.
  final InteractionKind kind;

  /// Scroll velocity (host-defined units); above the skim threshold it counts
  /// as a skim sample. Ignored for non-scroll interactions.
  final double scrollVelocity;

  @override
  List<Object?> get props => [atMs, kind, scrollVelocity];
}

/// The reader left [page] in [direction]. Finalizes the page (complete or
/// stash partial dwell).
final class PageExited extends ReadingEvent {
  /// Creates a page-exit event for [page] in [direction] at [atMs].
  const PageExited({
    required this.page,
    required this.direction,
    required int atMs,
  }) : super(atMs);

  /// The page being left.
  final int page;

  /// The direction of the exit.
  final ExitDirection direction;

  @override
  List<Object?> get props => [atMs, page, direction];
}

/// A presence heartbeat. Emit periodically (e.g. ~10s) while the reader is
/// foreground and the screen is on; credits engaged time for silent reading.
final class Tick extends ReadingEvent {
  /// Creates a heartbeat tick at [atMs].
  const Tick({required int atMs}) : super(atMs);
}

/// The reader explicitly marked the book as finished (e.g. from a
/// "mark as complete" affordance). Deterministically fast-forwards the
/// book to its terminal state: every content page completed, word count
/// capped at the book total, points and milestones caught up.
final class BookMarkedComplete extends ReadingEvent {
  /// Creates a mark-complete event at [atMs].
  const BookMarkedComplete({required int atMs}) : super(atMs);
}

/// The app moved to the background. Pauses engaged-time accrual.
final class AppBackgrounded extends ReadingEvent {
  /// Creates an app-backgrounded event at [atMs].
  const AppBackgrounded({required int atMs}) : super(atMs);
}

/// The screen turned off. Pauses engaged-time accrual.
final class ScreenOff extends ReadingEvent {
  /// Creates a screen-off event at [atMs].
  const ScreenOff({required int atMs}) : super(atMs);
}
