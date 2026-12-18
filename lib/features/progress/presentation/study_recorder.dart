import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../flashcards/presentation/flashcard_cubit.dart';
import '../../quizzes/presentation/quiz_cubit.dart';
import 'progress_cubit.dart';

/// Idle time (app left open) must not count as study time.
Duration _capped(Duration d, Duration max) => d > max ? max : d;

/// Writes each flashcard rating to [ProgressCubit].
class FlashcardRecorder extends StatefulWidget {
  const FlashcardRecorder({
    super.key,
    required this.materialId,
    required this.child,
  });

  final String materialId;
  final Widget child;

  @override
  State<FlashcardRecorder> createState() => _FlashcardRecorderState();
}

class _FlashcardRecorderState extends State<FlashcardRecorder> {
  late final ProgressCubit _progress = context.read<ProgressCubit>();
  late DateTime _since = _progress.now();

  @override
  void initState() {
    super.initState();
    _since; // Start the clock when the screen opens.
  }

  @override
  Widget build(BuildContext context) =>
      BlocListener<FlashcardCubit, FlashcardState>(
        listener: (context, state) {
          final at = _progress.now();
          if (state.index > 0) {
            final card = state.cards[state.index - 1];
            _progress.recordReview(
              widget.materialId,
              card.id,
              card.lastRating!,
              _capped(at.difference(_since), const Duration(minutes: 5)),
            );
          }
          _since = at;
        },
        child: widget.child,
      );
}

/// Writes each finished quiz to [ProgressCubit].
class QuizRecorder extends StatefulWidget {
  const QuizRecorder({
    super.key,
    required this.materialId,
    required this.child,
  });

  final String materialId;
  final Widget child;

  @override
  State<QuizRecorder> createState() => _QuizRecorderState();
}

class _QuizRecorderState extends State<QuizRecorder> {
  late final ProgressCubit _progress = context.read<ProgressCubit>();
  late DateTime _since = _progress.now();

  @override
  void initState() {
    super.initState();
    _since; // Start the clock when the screen opens.
  }

  @override
  Widget build(BuildContext context) => BlocListener<QuizCubit, QuizState>(
    listenWhen: (a, b) => a.finished != b.finished,
    listener: (context, state) {
      final at = _progress.now();
      if (state.finished) {
        _progress.recordQuiz(
          widget.materialId,
          state.scorePercent.round(),
          _capped(at.difference(_since), const Duration(minutes: 30)),
        );
      }
      _since = at;
    },
    child: widget.child,
  );
}
