import '../../../core/data/mock_data.dart';
import '../domain/study_generator.dart';
import '../domain/study_material.dart';

/// Placeholder used until the AI integration exists. Returns sample cards and
/// questions after [delay].
class MockStudyGenerator implements StudyGenerator {
  const MockStudyGenerator({this.delay = const Duration(seconds: 3)});

  final Duration delay;

  @override
  Future<GeneratedContent> generate(GenerationRequest request) async {
    await Future<void>.delayed(delay);
    final body = (request.text ?? '').trim();
    final name = request.fileName.replaceFirst(RegExp(r'\.[A-Za-z0-9]+$'), '');
    return GeneratedContent(
      summaryText:
          request.type == StudyMaterialType.pastedText && body.isNotEmpty
          ? (body.length <= 240
                ? body
                : '${body.substring(0, 240).trimRight()}…')
          : 'Summary of ${name.replaceAll(RegExp(r'[_\-]+'), ' ')}, '
                'generated from your upload.',
      flashcards: MockData.flashcards,
      questions: MockData.questions,
    );
  }
}
