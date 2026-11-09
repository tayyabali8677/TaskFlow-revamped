/// The whiteboard screen (S-55): the list of boards, and one board on the
/// canvas. A sibling route of Notes (`/whiteboard?board=<id>`), so hiding the
/// Notes module hides it.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/feedback/write_failed.dart';
import '../../di/canvas_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'whiteboard_panel.dart';

class WhiteboardScreen extends ConsumerWidget {
  const WhiteboardScreen({this.boardId, super.key});

  final String? boardId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final boards = ref.watch(whiteboardBoardsProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s5),
      child: ErrorBoundary<List<WhiteboardRow>>(
        value: boards,
        reportAs: 'Whiteboard',
        onRetry: () => ref.invalidate(whiteboardBoardsProvider),
        data: (context, list) {
          final board = boardId == null
              ? null
              : list.where((b) => b.id == boardId).firstOrNull;
          if (boardId != null && board == null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(title: l10n.wbTitle, back: true),
                const SizedBox(height: TfSpacing.s5),
                TfEmptyState.unavailable(
                  title: l10n.wbGoneTitle,
                  message: l10n.wbGoneMessage,
                ),
              ],
            );
          }
          if (board != null) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  title: board.title.isEmpty ? l10n.wbUntitled : board.title,
                  back: true,
                ),
                const SizedBox(height: TfSpacing.s3),
                Expanded(
                  child: WhiteboardPanel(
                    key: ValueKey('wb-panel-${board.id}'),
                    boardId: board.id,
                  ),
                ),
              ],
            );
          }
          return _BoardList(boards: list);
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.back});

  final String title;
  final bool back;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s3,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.headlineLarge),
        ),
        if (back)
          TfButton.tertiary(
            key: const ValueKey('wb-boards-link'),
            label: l10n.wbBoardsLink,
            onPressed: () => const WhiteboardRoute().go(context),
          ),
      ],
    );
  }
}

class _BoardList extends ConsumerStatefulWidget {
  const _BoardList({required this.boards});

  final List<WhiteboardRow> boards;

  @override
  ConsumerState<_BoardList> createState() => _BoardListState();
}

class _BoardListState extends ConsumerState<_BoardList> {
  Future<void> _create() async {
    final l10n = context.l10n;
    final field = TextEditingController();
    final title = await showTfDialog<String>(
      context,
      builder: (ctx) => TfDialog(
        title: l10n.wbNewBoardTitle,
        actions: [
          TfButton.tertiary(
            label: l10n.wbCancel,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TfButton.primary(
            key: const ValueKey('wb-create-confirm'),
            label: l10n.wbCreate,
            onPressed: () => Navigator.of(ctx).pop(field.text),
          ),
        ],
        body: TfTextField(
          key: const ValueKey('wb-create-field'),
          controller: field,
          autofocus: true,
          hintText: l10n.wbBoardNameHint,
          semanticLabel: l10n.wbBoardNameHint,
          reserveErrorSpace: false,
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
      ),
    );
    if (title == null || !mounted) return;
    final repo = ref.read(whiteboardRepositoryProvider);
    WhiteboardRow? made;
    final ok = await runWrite(
      context,
      ref,
      where: 'whiteboard.create',
      write: () async => made = await repo.createBoard(title: title),
    );
    if (ok && made != null && mounted) {
      WhiteboardRoute(boardId: made!.id).go(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final boards = widget.boards;
    final locale = Localizations.localeOf(context).toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s3,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.wbTitle,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            TfButton.primary(
              key: const ValueKey('wb-new-board'),
              label: l10n.wbNewBoard,
              onPressed: () => unawaited(_create()),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s5),
        Expanded(
          child: boards.isEmpty
              ? SingleChildScrollView(
                  child: TfEmptyState.firstUse(
                    key: const ValueKey('wb-first-use'),
                    title: l10n.wbFirstTitle,
                    message: l10n.wbFirstMessage,
                    actionLabel: l10n.wbNewBoard,
                    onAction: () => unawaited(_create()),
                  ),
                )
              : ListView.separated(
                  itemCount: boards.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: TfSpacing.s2),
                  itemBuilder: (context, i) {
                    final b = boards[i];
                    final name = b.title.isEmpty ? l10n.wbUntitled : b.title;
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        key: ValueKey('wb-board-${b.id}'),
                        title: Text(name),
                        subtitle: Text(
                          l10n.wbEdited(
                            DateFormat.yMMMd(locale).format(
                              DateTime.fromMillisecondsSinceEpoch(b.updatedAt),
                            ),
                          ),
                        ),
                        onTap: () => WhiteboardRoute(boardId: b.id).go(context),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
