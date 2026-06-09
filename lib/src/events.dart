import 'package:equatable/equatable.dart';

enum InteractionKind { scroll, tap, other }

enum ExitDirection { forward, backward, jump }

sealed class ReadingEvent extends Equatable {
  const ReadingEvent(this.atMs);

  final int atMs;

  @override
  List<Object?> get props => [atMs];
}

final class PageOpened extends ReadingEvent {
  const PageOpened({required this.page, required int atMs}) : super(atMs);

  final int page;

  @override
  List<Object?> get props => [atMs, page];
}

final class Interaction extends ReadingEvent {
  const Interaction({
    required this.kind,
    required int atMs,
    this.scrollVelocity = 0,
  }) : super(atMs);

  final InteractionKind kind;
  final double scrollVelocity;

  @override
  List<Object?> get props => [atMs, kind, scrollVelocity];
}

final class PageExited extends ReadingEvent {
  const PageExited({
    required this.page,
    required this.direction,
    required int atMs,
  }) : super(atMs);

  final int page;
  final ExitDirection direction;

  @override
  List<Object?> get props => [atMs, page, direction];
}

final class Tick extends ReadingEvent {
  const Tick({required int atMs}) : super(atMs);
}

final class AppBackgrounded extends ReadingEvent {
  const AppBackgrounded({required int atMs}) : super(atMs);
}

final class ScreenOff extends ReadingEvent {
  const ScreenOff({required int atMs}) : super(atMs);
}
