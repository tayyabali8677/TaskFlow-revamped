/// Live data of the templates screen (S-16 task templates, S-34 project
/// templates). One provider per part so a part that fails does not take the
/// others down: a template whose items cannot be read still shows its card.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../di/notes_providers.dart';
import '../../router/app_routes.dart';

/// Which list the screen shows. Kept for the session.
final class TemplateKindController extends Notifier<TemplateKind> {
  @override
  TemplateKind build() => TemplateKind.task;

  void select(TemplateKind kind) => state = kind;
}

final templateKindProvider =
    NotifierProvider<TemplateKindController, TemplateKind>(
  TemplateKindController.new,
);

/// Writes the built-in templates that are missing, once per start (safe to
/// repeat). The lists wait for it; if it fails the built-in part shows an
/// error with a retry and the custom templates still show.
final builtInTemplatesProvider = FutureProvider.autoDispose<int>(
  (ref) => ref.watch(templateRepositoryProvider).ensureBuiltIns(),
);

/// Every live template of [kind], built-ins first, live.
final templatesProvider =
    StreamProvider.autoDispose.family<List<TemplateRow>, TemplateKind>(
  (ref, kind) =>
      ref.watch(templateRepositoryProvider).watchList(kind: kind.name),
);

/// The items of one template, re-read when the lists change.
final templateItemsProvider =
    FutureProvider.autoDispose.family<List<TemplateItemRow>, String>((ref, id) {
  for (final kind in TemplateKind.values) {
    ref.watch(templatesProvider(kind));
  }
  return ref.watch(templateRepositoryProvider).itemsOf(id);
});
