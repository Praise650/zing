import '../../flashcards/domain/flashcard.dart';
import '../../quizzes/domain/quiz_question.dart';
import 'study_material.dart';

/// What the app knows about a piece of study material before generation.
class GenerationRequest {
  const GenerationRequest({
    required this.fileName,
    required this.type,
    this.text,
    this.filePath,
  });

  final String fileName;
  final StudyMaterialType type;

  /// Pasted text, or the contents of a plain-text file.
  final String? text;

  /// The picked document or photo on this device, when there is one.
  final String? filePath;
}

/// What the app needs back to build a study set.
class GeneratedContent {
  const GeneratedContent({
    required this.summaryText,
    this.title,
    this.keyConcepts = const [],
    this.takeaways = const [],
    this.flashcards = const [],
    this.questions = const [],
  });

  /// Overrides the title derived from the file name.
  final String? title;
  final String summaryText;
  final List<String> keyConcepts;
  final List<String> takeaways;
  final List<Flashcard> flashcards;
  final List<QuizQuestion> questions;
}

/// A failure whose [message] is safe to show to the user.
class GenerationException implements Exception {
  const GenerationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The boundary between the app and the AI integration. Implement this and
/// pass it to `ZingApp(generator: ...)`; nothing else needs to change.
abstract interface class StudyGenerator {
  /// Throws [GenerationException] when the material cannot be processed.
  Future<GeneratedContent> generate(GenerationRequest request);
}
