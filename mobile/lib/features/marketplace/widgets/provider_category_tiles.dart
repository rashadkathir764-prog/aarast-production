import 'package:flutter/material.dart';

import '../../../core/experience_v3/aarast_v3.dart';
import '../../../core/l10n/aarast_text.dart';
import '../../../core/widgets/aarast_pressable.dart';
import 'provider_board_view.dart' show providerServiceIcon;

/// One category's tile: its id, the name the reader reads, and how many
/// providers it opens (the server's count).
class ProviderCategoryTile {
  const ProviderCategoryTile({
    required this.id,
    required this.name,
    required this.count,
  });

  final String id;
  final String name;
  final int count;
}

/// D179-3: «التصنيفات» on the directory's «الكل» page: a tile for each
/// category with its name and count; a tap opens the category. The tile's
/// picture is the category's icon on the plan's soft colour until its own
/// picture has a source (P4, Rashad's word).
class ProviderCategoryTiles extends StatelessWidget {
  const ProviderCategoryTiles({
    required this.tiles,
    required this.onOpen,
    super.key,
  });

  final List<ProviderCategoryTile> tiles;
  final ValueChanged<String> onOpen;

  /// A tile's width: wide enough for a name over two lines at text 1.3.
  static const _tileWidth = AarastV3Space.x16 + AarastV3Space.x8;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AarastV3Density.pageHorizontal,
          ),
          child: Text(
            aarastText.providersCategoriesTitle,
            style: JourneyType.of(JourneyType.lead, weight: JourneyType.bold),
          ),
        ),
        const SizedBox(height: AarastV3Space.x2),
        SingleChildScrollView(
          key: const ValueKey('provider-category-tiles'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AarastV3Density.pageHorizontal,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, tile) in tiles.indexed) ...[
                if (index > 0) const SizedBox(width: AarastV3Space.x3),
                SizedBox(
                  width: _tileWidth,
                  child: _Tile(tile: tile, onTap: () => onOpen(tile.id)),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.tile, required this.onTap});

  final ProviderCategoryTile tile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = aarastText.providersCount(tile.count);
    return Semantics(
      button: true,
      label: '${tile.name} $count',
      onTap: onTap,
      excludeSemantics: true,
      child: AarastPressable(
        key: ValueKey('provider-category-tile-${tile.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(AarastV3Radius.card),
        // The picture rounds itself; a rounded clip on the whole tile would
        // cut the count's first figure at the bottom corner.
        clip: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Rashad 2026-12-06 (D188): square, the tiles took half the first
            // screen for what the chips above already say; a low band keeps
            // the icon and lets the providers' photos show.
            AspectRatio(
              aspectRatio: 1.6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.accent.primarySoft,
                  borderRadius: BorderRadius.circular(AarastV3Radius.card),
                ),
                child: Icon(
                  providerServiceIcon(tile.name),
                  size: AarastV3Icon.xl,
                  color: context.accent.primary,
                ),
              ),
            ),
            const SizedBox(height: AarastV3Space.x2),
            Text(
              tile.name,
              maxLines: 2,
              style: JourneyType.of(JourneyType.body, weight: JourneyType.bold),
            ),
            Text(
              count,
              style: JourneyType.of(
                JourneyType.small,
                color: AarastV3Color.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
