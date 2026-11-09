/// The card collection (S-71): every card of the catalogue, owned or locked.
///
/// A card you do not own is a locked silhouette with its name and rarity, so
/// the screen is never blank; its unlock hint is in the detail. Rarity is
/// always written, never only a colour. The card names, descriptions and hints
/// come from the catalogue in tf_domain (English until the translation pass).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import 'character_screen.dart'
    show SectionHeading, sectionError, sectionLoading;
import 'progression_providers.dart';

String rarityName(AppLocalizations l10n, CardRarity r) => switch (r) {
      CardRarity.common => l10n.rcardRarityCommon,
      CardRarity.rare => l10n.rcardRarityRare,
      CardRarity.epic => l10n.rcardRarityEpic,
      CardRarity.legendary => l10n.rcardRarityLegendary,
    };

enum _OwnedFilter { all, owned, locked }

/// The collection: progress per rarity, filters and the grid.
class CardsSection extends ConsumerStatefulWidget {
  const CardsSection({super.key});

  @override
  ConsumerState<CardsSection> createState() => _CardsSectionState();
}

class _CardsSectionState extends ConsumerState<CardsSection> {
  CardRarity? _rarity;
  _OwnedFilter _owned = _OwnedFilter.all;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final board = ref.watch(cardBoardProvider);
    return board.when(
      skipLoadingOnReload: true,
      loading: () => sectionLoading(context, rows: 6),
      error: (_, __) => sectionError(context,
          onRetry: () => ref.invalidate(cardBoardProvider)),
      data: (owned) {
        final shown = [
          for (final c in cardCatalogue)
            if ((_rarity == null || c.rarity == _rarity) &&
                switch (_owned) {
                  _OwnedFilter.all => true,
                  _OwnedFilter.owned => owned.containsKey(c.key),
                  _OwnedFilter.locked => !owned.containsKey(c.key),
                })
              c,
        ];
        return Column(
          key: const ValueKey('rcard-collection'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.rcardHeading),
            Text(
              l10n.rcardProgressLine(owned.length, cardCatalogue.length),
              key: const ValueKey('rcard-progress'),
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: TfSpacing.s3),
            _RarityProgress(owned: owned.keys.toSet()),
            const SizedBox(height: TfSpacing.s5),
            _Filters(
              rarity: _rarity,
              owned: _owned,
              onRarity: (r) => setState(() => _rarity = r),
              onOwned: (o) => setState(() => _owned = o),
            ),
            const SizedBox(height: TfSpacing.s5),
            if (shown.isEmpty)
              TfEmptyState.noResults(
                title: l10n.rcardNoMatchTitle,
                message: l10n.rcardNoMatchBody,
                clearLabel: l10n.rcardClearFilters,
                onClear: () => setState(() {
                  _rarity = null;
                  _owned = _OwnedFilter.all;
                }),
              )
            else
              _CardGrid(cards: shown, owned: owned),
          ],
        );
      },
    );
  }
}

class _RarityProgress extends StatelessWidget {
  const _RarityProgress({required this.owned});

  final Set<String> owned;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    return Wrap(
      spacing: TfSpacing.s5,
      runSpacing: TfSpacing.s2,
      children: [
        for (final r in CardRarity.values)
          Text(
            l10n.rcardRarityProgress(
              rarityName(l10n, r),
              cardCatalogue
                  .where((card) => card.rarity == r && owned.contains(card.key))
                  .length,
              cardCatalogue.where((card) => card.rarity == r).length,
            ),
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
      ],
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({
    required this.rarity,
    required this.owned,
    required this.onRarity,
    required this.onOwned,
  });

  final CardRarity? rarity;
  final _OwnedFilter owned;
  final ValueChanged<CardRarity?> onRarity;
  final ValueChanged<_OwnedFilter> onOwned;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s3,
      children: [
        TfChip.selectable(
          key: const ValueKey('rcard-rarity-all'),
          label: l10n.rcardFilterAll,
          selected: rarity == null,
          onSelectedChanged: (_) => onRarity(null),
        ),
        for (final r in CardRarity.values)
          TfChip.selectable(
            key: ValueKey('rcard-rarity-${r.wire}'),
            label: rarityName(l10n, r),
            selected: rarity == r,
            onSelectedChanged: (_) => onRarity(rarity == r ? null : r),
          ),
        TfChip.selectable(
          key: const ValueKey('rcard-owned-owned'),
          label: l10n.rcardStateOwned,
          selected: owned == _OwnedFilter.owned,
          onSelectedChanged: (_) => onOwned(
            owned == _OwnedFilter.owned ? _OwnedFilter.all : _OwnedFilter.owned,
          ),
        ),
        TfChip.selectable(
          key: const ValueKey('rcard-owned-locked'),
          label: l10n.rcardStateLocked,
          selected: owned == _OwnedFilter.locked,
          onSelectedChanged: (_) => onOwned(
            owned == _OwnedFilter.locked
                ? _OwnedFilter.all
                : _OwnedFilter.locked,
          ),
        ),
      ],
    );
  }
}

class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.cards, required this.owned});

  final List<CardDef> cards;
  final Map<String, LocalDate> owned;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        const gap = TfSpacing.s4;
        final cols = (box.maxWidth / 170).floor().clamp(1, 6);
        final width = (box.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final card in cards)
              SizedBox(
                width: width,
                child: CardTile(card: card, earned: owned[card.key]),
              ),
          ],
        );
      },
    );
  }
}

/// One card of the grid. [earned] is null for a locked card.
class CardTile extends StatelessWidget {
  const CardTile({super.key, required this.card, required this.earned});

  final CardDef card;
  final LocalDate? earned;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final owned = earned != null;
    final rarity = rarityName(l10n, card.rarity);
    final state = owned ? l10n.rcardStateOwned : l10n.rcardStateLocked;
    return Semantics(
      button: true,
      label: l10n.rcardTileLabel(card.name, rarity, state),
      excludeSemantics: true,
      onTap: () => showCardDetail(context, card, earned),
      child: InkWell(
        key: ValueKey('rcard-${card.key}'),
        borderRadius: BorderRadius.circular(TfRadius.md),
        onTap: () => showCardDetail(context, card, earned),
        child: Container(
          padding: const EdgeInsets.all(TfSpacing.s4),
          decoration: BoxDecoration(
            color: owned ? c.surface : c.surfaceSubtle,
            borderRadius: BorderRadius.circular(TfRadius.md),
            border: Border.all(
              color: c.borderDivider,
              // Rarity is also a shape: a heavier outline for the rarer.
              width: 1 + card.rarity.index * 0.75,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardArt(card: card, owned: owned, size: 40),
              const SizedBox(height: TfSpacing.s3),
              Text(card.name, style: theme.textTheme.titleSmall),
              Text(
                rarity,
                style:
                    theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
              ),
              Text(
                owned ? _earnedText(context, earned!) : l10n.rcardStateLocked,
                style:
                    theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _earnedText(BuildContext context, LocalDate date) {
  final locale = Localizations.localeOf(context).toString();
  final l10n = context.l10n;
  return l10n.rcardEarnedOn(DateFormat.yMMMd(locale).format(dateTimeOf(date)));
}

/// The art of a card: its emoji, or a dimmed lock for a locked one. With
/// [reveal] it turns over once; with reduced motion it only fades.
class CardArt extends StatefulWidget {
  const CardArt({
    super.key,
    required this.card,
    required this.owned,
    this.size = 48,
    this.reveal = false,
  });

  final CardDef card;
  final bool owned;
  final double size;
  final bool reveal;

  @override
  State<CardArt> createState() => _CardArtState();
}

class _CardArtState extends State<CardArt> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  @override
  void initState() {
    super.initState();
    if (widget.reveal) {
      // The duration is set from the motion tokens in didChangeDependencies.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = TfMotion.of(context);
    final c = TfColorSet.of(context);
    _controller.duration = motion.deliberate;
    final face = ExcludeSemantics(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: Center(
          child: widget.owned
              ? Text(
                  widget.card.emoji,
                  style: TextStyle(fontSize: widget.size * 0.7),
                )
              : Icon(
                  Icons.lock_outline,
                  size: widget.size * 0.6,
                  color: c.textSecondary,
                ),
        ),
      ),
    );
    if (!widget.reveal) return face;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = motion.celebrate.transform(_controller.value.clamp(0.0, 1.0));
        if (!motion.allowsMovement) {
          return Opacity(opacity: _controller.value, child: child);
        }
        return Opacity(
          opacity: _controller.value.clamp(0.0, 1.0),
          child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
        );
      },
      child: face,
    );
  }
}

/// The detail of a card: a sheet on both platforms (the grid is tapped, with
/// a keyboard Enter on desktop).
Future<void> showCardDetail(
  BuildContext context,
  CardDef card,
  LocalDate? earned,
) {
  final l10n = context.l10n;
  return showTfSheet<void>(
    context,
    dismissLabel: l10n.rcardClose,
    title: card.name,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final c = TfColorSet.of(ctx);
      final owned = earned != null;
      return Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CardArt(card: card, owned: owned, size: 56),
                const SizedBox(width: TfSpacing.s4),
                Expanded(
                  child: Text(
                    '${rarityName(l10n, card.rarity)} · ${card.category.label}',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: c.textSecondary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            if (owned) ...[
              Text(card.description),
              const SizedBox(height: TfSpacing.s3),
              Text(
                _earnedText(ctx, earned),
                key: const ValueKey('rcard-detail-earned'),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: c.textSecondary),
              ),
            ] else ...[
              Text(l10n.rcardHintHeading, style: theme.textTheme.titleSmall),
              const SizedBox(height: TfSpacing.s2),
              Text(card.hint, key: const ValueKey('rcard-detail-hint')),
            ],
            const SizedBox(height: TfSpacing.s5),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TfButton.secondary(
                label: l10n.rcardClose,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ),
          ],
        ),
      );
    },
  );
}
