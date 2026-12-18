import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_radius.dart';
import '../../../core/extensions/build_context_extensions.dart';
import '../../../core/widgets/zing_badge.dart';
import '../../../core/widgets/zing_button.dart';
import '../../../core/widgets/zing_card.dart';
import '../../../core/widgets/zing_icon_button.dart';
import '../../../core/widgets/zing_section_label.dart';
import '../../../core/widgets/zing_segmented.dart';
import '../../materials/data/material_file_store.dart';
import '../../materials/domain/study_generator.dart';
import '../../materials/domain/study_material.dart';
import '../../materials/presentation/materials_cubit.dart';
import '../../progress/presentation/progress_cubit.dart';

enum _DetailTab { preview, summary }

class MaterialDetailScreen extends StatefulWidget {
  const MaterialDetailScreen({super.key, required this.material});

  final StudyMaterial material;

  @override
  State<MaterialDetailScreen> createState() => _MaterialDetailScreenState();
}

class _MaterialDetailScreenState extends State<MaterialDetailScreen> {
  _DetailTab _tab = _DetailTab.summary;

  bool _regenerating = false;

  StudyMaterial get m => widget.material;

  void _toggleSaved() {
    context.read<MaterialsCubit>().update(
      m.copyWith(bookmarked: !m.bookmarked),
    );
    _toast(m.bookmarked ? 'Removed from saved' : 'Saved to library');
  }

  Future<void> _regenerate() async {
    final materials = context.read<MaterialsCubit>();
    final progress = context.read<ProgressCubit>();
    final generator = context.read<StudyGenerator>();
    final messenger = ScaffoldMessenger.of(context);
    final id = m.id;
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    setState(() => _regenerating = true);
    say('Regenerating summary…');
    try {
      final content = await generator.generate(
        GenerationRequest(
          fileName: m.title,
          type: m.type,
          text: m.sourceText,
          filePath: m.sourcePath,
        ),
      );
      // It may have been renamed or deleted while we waited.
      final current = materials.find(id);
      if (current == null) return;
      materials.update(
        current.copyWith(
          summaryText: content.summaryText,
          keyConcepts: content.keyConcepts.isEmpty ? null : content.keyConcepts,
          takeaways: content.takeaways.isEmpty ? null : content.takeaways,
          flashcards: content.flashcards.isEmpty ? null : content.flashcards,
          questions: content.questions.isEmpty ? null : content.questions,
        ),
      );
      if (content.flashcards.isNotEmpty) progress.forget(id);
      say('Summary updated');
    } catch (e) {
      say(
        e is GenerationException
            ? e.message
            : 'Could not regenerate. Try again.',
      );
    } finally {
      if (mounted) setState(() => _regenerating = false);
    }
  }

  Future<void> _rename() async {
    final materials = context.read<MaterialsCubit>();
    final title = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(initial: m.title),
    );
    final clean = title?.trim() ?? '';
    final current = materials.find(m.id);
    if (clean.isNotEmpty && current != null) {
      materials.update(current.copyWith(title: clean));
    }
  }

  Future<void> _delete() async {
    final materials = context.read<MaterialsCubit>();
    final progress = context.read<ProgressCubit>();
    final router = GoRouter.of(context);
    final files = context.read<MaterialFileStore>();
    final id = m.id;
    final sourcePath = m.sourcePath;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Delete material?'),
        content: Text('"${m.title}" and its cards will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // Leave first so this screen never rebuilds without its material.
    router.canPop() ? router.pop() : router.go('/home');
    materials.remove(id);
    progress.forget(id);
    await files.delete(sourcePath);
  }

  void _toast(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final t = context.text;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ZingIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/home'),
                  ),
                  const Spacer(),
                  PopupMenuButton<VoidCallback>(
                    tooltip: 'More options',
                    icon: Icon(Icons.more_horiz, color: c.textSecondary),
                    onSelected: (action) => action(),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: _rename,
                        child: const Text('Rename'),
                      ),
                      PopupMenuItem(
                        value: _delete,
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(m.title, style: t.titleLarge?.copyWith(letterSpacing: -.3)),
              const SizedBox(height: 4),
              Text(
                m.meta,
                style: t.bodySmall?.copyWith(color: c.textSecondary),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (m.hasSummary) const ZingBadge('Summary ready'),
                  if (m.flashcards.isNotEmpty)
                    ZingBadge('${m.flashcards.length} cards'),
                  if (m.questions.isNotEmpty)
                    const ZingBadge('Quiz new', tone: ZingTone.warning),
                ],
              ),
              const SizedBox(height: 14),
              ZingSegmented<_DetailTab>(
                expand: true,
                options: const {
                  _DetailTab.preview: 'Preview',
                  _DetailTab.summary: 'AI Summary',
                },
                value: _tab,
                onChanged: (v) => setState(() => _tab = v),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: ZingCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 16,
                  ),
                  child: SingleChildScrollView(
                    child: _tab == _DetailTab.summary
                        ? _SummaryBody(material: m)
                        : Text(
                            m.sourceText ??
                                'Original document preview is not available in this prototype.',
                            style: t.bodyLarge?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    flex: 10,
                    child: ZingButton(
                      label: 'Copy',
                      variant: ZingButtonVariant.outlined,
                      compact: true,
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: m.summaryText ?? ''),
                        );
                        _toast('Summary copied');
                      },
                    ),
                  ),
                  Expanded(
                    flex: 10,
                    child: ZingButton(
                      label: m.bookmarked ? 'Saved' : 'Save',
                      variant: ZingButtonVariant.outlined,
                      compact: true,
                      onPressed: _toggleSaved,
                    ),
                  ),
                  Expanded(
                    flex: 13,
                    child: ZingButton(
                      label: 'Regenerate',
                      variant: ZingButtonVariant.tonal,
                      compact: true,
                      onPressed: _regenerating ? null : _regenerate,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: ZingButton(
                      label: 'Flashcards',
                      icon: Icons.style_outlined,
                      onPressed: m.flashcards.isEmpty
                          ? null
                          : () => context.push('/flashcards/${m.id}'),
                    ),
                  ),
                  Expanded(
                    child: ZingButton(
                      label: 'Quiz',
                      icon: Icons.quiz_outlined,
                      onPressed: m.questions.isEmpty
                          ? null
                          : () => context.push('/quiz/${m.id}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryBody extends StatelessWidget {
  const _SummaryBody({required this.material});
  final StudyMaterial material;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ZingSectionLabel('Overview', color: c.primary),
        const SizedBox(height: 10),
        Text(
          material.summaryText ?? 'No summary yet.',
          style: context.text.bodyLarge?.copyWith(height: 1.65),
        ),
        if (material.keyConcepts.isNotEmpty) ...[
          const SizedBox(height: 14),
          ZingSectionLabel('Key concepts', color: c.primary),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in material.keyConcepts)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.primarySurface,
                    borderRadius: AppRadius.chipAll,
                  ),
                  child: Text(
                    k,
                    style: context.text.labelMedium?.copyWith(
                      color: c.primaryDark,
                    ),
                  ),
                ),
            ],
          ),
        ],
        if (material.takeaways.isNotEmpty) ...[
          const SizedBox(height: 14),
          ZingSectionLabel('Takeaways', color: c.primary),
          const SizedBox(height: 10),
          for (final t in material.takeaways)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '•',
                    style: context.text.bodyMedium?.copyWith(color: c.primary),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(t, style: context.text.bodyMedium)),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() => Navigator.of(context).pop(_controller.text);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rename material'),
    content: TextField(
      controller: _controller,
      autofocus: true,
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(onPressed: _save, child: const Text('Rename')),
    ],
  );
}
