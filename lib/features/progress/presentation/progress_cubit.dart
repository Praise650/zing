import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../../flashcards/domain/flashcard.dart';
import '../domain/study_log.dart';

/// The user's study history, persisted on device.
class ProgressCubit extends HydratedCubit<StudyLog> {
  ProgressCubit({DateTime Function()? now})
    : now = now ?? DateTime.now,
      super(const StudyLog());

  final DateTime Function() now;

  void recordReview(
    String materialId,
    String cardId,
    ConfidenceRating rating,
    Duration spent,
  ) => emit(
    state.review(
      materialId: materialId,
      cardId: cardId,
      rating: rating,
      at: now(),
      spent: spent,
    ),
  );

  void recordQuiz(String materialId, int percent, Duration spent) => emit(
    state.quiz(
      materialId: materialId,
      percent: percent,
      at: now(),
      spent: spent,
    ),
  );

  void forget(String materialId) => emit(state.forget(materialId));

  @override
  StudyLog? fromJson(Map<String, dynamic> json) => StudyLog.fromJson(json);

  @override
  Map<String, dynamic> toJson(StudyLog state) => state.toJson();
}
