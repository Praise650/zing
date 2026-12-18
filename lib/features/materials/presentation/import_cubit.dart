import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/mock_study_generator.dart';
import '../domain/study_generator.dart';
import '../domain/study_material.dart';

class ImportState extends Equatable {
  const ImportState({
    this.status = ProcessingStatus.idle,
    this.fileName,
    this.progress = 0,
    this.errorMessage,
    this.material,
  });

  final ProcessingStatus status;
  final String? fileName;

  /// Upload progress, 0.0 to 1.0.
  final double progress;
  final String? errorMessage;

  /// The material created once [status] is [ProcessingStatus.ready].
  final StudyMaterial? material;

  @override
  List<Object?> get props => [
    status,
    fileName,
    progress,
    errorMessage,
    material,
  ];
}

/// Import pipeline: upload (1.5s) -> processing ([StudyGenerator]) -> ready.
/// Upload progress is simulated because nothing leaves the device yet.
class ImportCubit extends Cubit<ImportState> {
  ImportCubit({
    this.uploadDuration = const Duration(milliseconds: 1500),
    this.processingDuration = const Duration(seconds: 3),
    this.tick = const Duration(milliseconds: 50),
    this.onImported,
    StudyGenerator? generator,
    DateTime Function()? now,
  }) : _generator = generator ?? MockStudyGenerator(delay: processingDuration),
       _now = now ?? DateTime.now,
       super(const ImportState());

  final StudyGenerator _generator;

  /// Bumped on every start and cancel so late results are ignored.
  int _run = 0;

  /// Called with the finished material, e.g. to add it to the library.
  final void Function(StudyMaterial material)? onImported;
  final DateTime Function() _now;

  final Duration uploadDuration;
  final Duration processingDuration;
  final Duration tick;
  Timer? _timer;

  bool _failNext = false;
  StudyMaterialType _type = StudyMaterialType.pdf;
  String? _text;
  String? _path;

  /// Makes the next run end in a failure (demo of the error state).
  void failNextRun() => _failNext = true;

  /// Repeats the last [start] call, e.g. after a failure.
  void retry() => start(
    state.fileName ?? 'file.pdf',
    type: _type,
    text: _text,
    filePath: _path,
  );

  /// Shows [message] without running the pipeline, e.g. for a rejected file.
  void reject(String fileName, String message) {
    cancel();
    emit(
      ImportState(
        status: ProcessingStatus.failed,
        fileName: fileName,
        errorMessage: message,
      ),
    );
  }

  void start(
    String fileName, {
    StudyMaterialType type = StudyMaterialType.pdf,
    String? text,
    String? filePath,
  }) {
    _timer?.cancel();
    final run = ++_run;
    _type = type;
    _text = text;
    _path = filePath;
    final fail = _failNext;
    _failNext = false;
    emit(
      ImportState(
        status: ProcessingStatus.uploading,
        fileName: fileName,
        progress: 0,
      ),
    );
    final steps = (uploadDuration.inMicroseconds / tick.inMicroseconds).ceil();
    var step = 0;
    _timer = Timer.periodic(tick, (t) {
      step++;
      if (step < steps) {
        emit(
          ImportState(
            status: ProcessingStatus.uploading,
            fileName: fileName,
            progress: step / steps,
          ),
        );
        return;
      }
      t.cancel();
      emit(
        ImportState(
          status: ProcessingStatus.processing,
          fileName: fileName,
          progress: 1,
        ),
      );
      _process(
        run,
        GenerationRequest(
          fileName: fileName,
          type: type,
          text: text,
          filePath: filePath,
        ),
        fail,
      );
    });
  }

  Future<void> _process(int run, GenerationRequest request, bool fail) async {
    final fileName = request.fileName;
    StudyMaterial material;
    try {
      final content = await _generator.generate(request);
      if (fail) {
        throw const GenerationException(
          'The PDF is password protected. Remove the password and try again.',
        );
      }
      material = _buildMaterial(request, content);
    } catch (e) {
      if (run != _run || isClosed) return;
      emit(
        ImportState(
          status: ProcessingStatus.failed,
          fileName: fileName,
          errorMessage: e is GenerationException
              ? e.message
              : 'Something went wrong. Try again.',
        ),
      );
      return;
    }
    if (run != _run || isClosed) return;
    onImported?.call(material);
    emit(
      ImportState(
        status: ProcessingStatus.ready,
        fileName: fileName,
        progress: 1,
        material: material,
      ),
    );
  }

  StudyMaterial _buildMaterial(
    GenerationRequest request,
    GeneratedContent content,
  ) {
    final now = _now();
    final pasted = request.type == StudyMaterialType.pastedText;
    final body = (request.text ?? '').trim();
    final title =
        content.title ??
        (pasted && body.isNotEmpty
            ? _truncate(body.split('\n').first, 40)
            : request.fileName
                  .replaceFirst(RegExp(r'\.[A-Za-z0-9]+$'), '')
                  .replaceAll(RegExp(r'[_\-]+'), ' '));
    final kind = switch (request.type) {
      StudyMaterialType.pastedText => 'Pasted text',
      StudyMaterialType.note => 'Note',
      StudyMaterialType.scan => 'Scan',
      StudyMaterialType.pdf => 'PDF',
    };
    return StudyMaterial(
      id: 'import-${now.microsecondsSinceEpoch}',
      title: title,
      type: request.type,
      createdAt: now,
      lastAccessed: now,
      status: ProcessingStatus.ready,
      meta: '$kind · Added today',
      summaryText: content.summaryText,
      keyConcepts: content.keyConcepts,
      takeaways: content.takeaways,
      flashcards: content.flashcards,
      questions: content.questions,
      sourceText: request.text,
      sourcePath: request.filePath,
    );
  }

  static String _truncate(String s, int max) =>
      s.length <= max ? s : '${s.substring(0, max).trimRight()}…';

  void cancel() {
    _run++;
    _timer?.cancel();
    emit(const ImportState());
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
