import 'dart:math';

import 'package:familydirectory/core/application/dtos/person.dto.dart';
import 'package:familydirectory/core/application/dtos/tree_node.dto.dart';
import 'package:familydirectory/core/domain/model/enums.dart';
import 'package:familydirectory/infrastructure/api/providers/data.providers.dart';
import 'package:familydirectory/ui/pages/tree/tree_layout.dart';
import 'package:familydirectory/ui/router/app_router.dart';
import 'package:familydirectory/ui/theme/app_colors.dart';
import 'package:familydirectory/ui/widgets/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Arbre généalogique ego-centré (BRIEF §5.5). Seul écran qui montre les défunts
/// (✝). Vraie disposition d'arbre : couples reliés, enfants centrés sous leurs
/// parents, pan/zoom. La géométrie est calculée par [TreeLayout].
class TreePage extends ConsumerWidget {
  const TreePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);

    return viewAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (view) {
        final nodes = service.treeNodes(view);
        if (nodes.isEmpty) {
          return const Center(child: Text('Aucun membre dans l’arbre pour le moment.'));
        }
        return TreeCanvas(layout: TreeLayout.build(nodes, view.egoId));
      },
    );
  }
}

/// Canevas pannable/zoomable de l'arbre, recentré sur l'ego à l'ouverture.
class TreeCanvas extends StatefulWidget {
  final TreeLayout layout;
  const TreeCanvas({super.key, required this.layout});

  @override
  State<TreeCanvas> createState() => _TreeCanvasState();
}

class _TreeCanvasState extends State<TreeCanvas> {
  final _controller = TransformationController();
  Size? _viewport;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Cadre l'arbre entier dans la fenêtre (ajusté et centré), sans agrandir
  /// au-delà de 1. Sert au cadrage initial comme au bouton « recentrer ».
  void _frameTree(Size viewport) {
    if (viewport.isEmpty) return;
    final s = widget.layout.size;
    final scale = min(viewport.width / s.width, viewport.height / s.height).clamp(0.4, 1.0);
    final tx = (viewport.width - s.width * scale) / 2;
    final ty = (viewport.height - s.height * scale) / 2;
    // Échelle sur la diagonale + translation en colonne 3 (écran = échelle·monde + t).
    _controller.value = Matrix4.identity()
      ..setEntry(0, 0, scale)
      ..setEntry(1, 1, scale)
      ..setEntry(2, 2, scale)
      ..setEntry(0, 3, tx)
      ..setEntry(1, 3, ty);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // Hauteur réservée par la barre de navigation flottante (extendBody) : on
    // remonte les éléments ancrés en bas pour qu'ils passent au-dessus d'elle.
    final navInset = MediaQuery.of(context).padding.bottom;
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        if (_viewport != viewport) {
          _viewport = viewport;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _frameTree(viewport);
          });
        }

        return Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(
                color: colors.background,
                child: InteractiveViewer(
                  transformationController: _controller,
                  constrained: false,
                  minScale: 0.4,
                  maxScale: 2.5,
                  boundaryMargin: const EdgeInsets.all(600),
                  child: SizedBox.fromSize(
                    size: widget.layout.size,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _EdgePainter(layout: widget.layout, colors: colors),
                          ),
                        ),
                        for (final entry in widget.layout.rects.entries)
                          Positioned(
                            left: entry.value.left,
                            top: entry.value.top,
                            width: entry.value.width,
                            height: entry.value.height,
                            child: _PersonCard(
                              node: widget.layout.nodeById[entry.key]!,
                              onTap: () => context.push(AppRoutes.person(entry.key)),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Bouton de recentrage empilé au-dessus de la barre des non-rattachés :
            // la Column garantit qu'il ne la chevauche jamais (pas de marge codée
            // en dur). Sans barre, il dégage la nav flottante via le padding.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: EdgeInsets.only(
                      right: 16,
                      bottom: widget.layout.unlinked.isEmpty ? navInset + 16 : 16,
                    ),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _RecenterButton(
                        onTap: () {
                          if (_viewport != null) _frameTree(_viewport!);
                        },
                      ),
                    ),
                  ),
                  if (widget.layout.unlinked.isNotEmpty)
                    _UnlinkedBar(people: widget.layout.unlinked, bottomInset: navInset),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Carte d'une personne dans l'arbre : bande de catégorie, avatar, prénom, et
/// soit la relation à l'ego (vivants), soit les dates (défunts).
class _PersonCard extends StatelessWidget {
  final TreeNodeDto node;
  final VoidCallback onTap;
  const _PersonCard({required this.node, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final p = node.person;
    final isEgo = p.isSelf;
    final accent = _categoryColor(colors, p.category, p.isDeceased);

    return Material(
      color: p.isDeceased
          ? colors.surfaceAlt
          : (isEgo ? colors.accentSoft : colors.surface),
      elevation: 1.5,
      shadowColor: Colors.black.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isEgo ? colors.accent : colors.outline,
              width: isEgo ? 2 : 1,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 5, color: accent),
                const SizedBox(width: 9),
                Center(child: PersonAvatar(person: p, radius: 16)),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.isDeceased ? '✝ ${p.firstName}' : p.firstName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.isDeceased ? colors.deceased : colors.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        _subtitle(p),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: colors.textMuted, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _subtitle(PersonDto p) {
    if (p.isDeceased) {
      final birth = p.birthDate?.year;
      final death = p.deathYear;
      if (birth != null && death != null) return '$birth – $death';
      if (death != null) return '✝ $death';
    }
    return p.relationLabel;
  }
}

Color _categoryColor(AppColors c, LinkCategory category, bool deceased) {
  if (deceased) return c.deceased;
  return switch (category) {
    LinkCategory.self => c.accent,
    LinkCategory.parent || LinkCategory.child => c.terracotta,
    LinkCategory.sibling || LinkCategory.spouse => c.accent,
    LinkCategory.extended => c.onExtended,
  };
}

/// Trace les liens (couples + filiation) derrière les cartes.
class _EdgePainter extends CustomPainter {
  final TreeLayout layout;
  final AppColors colors;
  const _EdgePainter({required this.layout, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final branch = Paint()
      ..color = colors.textMuted.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final couple = Paint()
      ..color = colors.terracotta
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    for (final f in layout.families) {
      final path = Path()
        ..moveTo(f.parentX, f.parentBottomY)
        ..lineTo(f.parentX, f.busY);
      final xs = [f.parentX, ...f.childTops.map((o) => o.dx)];
      path
        ..moveTo(xs.reduce(min), f.busY)
        ..lineTo(xs.reduce(max), f.busY);
      for (final o in f.childTops) {
        path
          ..moveTo(o.dx, f.busY)
          ..lineTo(o.dx, o.dy);
      }
      canvas.drawPath(path, branch);
    }

    for (final c in layout.couples) {
      canvas.drawLine(c.a, c.b, couple);
    }
  }

  @override
  bool shouldRepaint(_EdgePainter old) => old.layout != layout || old.colors != colors;
}

/// Bouton flottant « recentrer sur moi ».
class _RecenterButton extends StatelessWidget {
  final VoidCallback onTap;
  const _RecenterButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: colors.surface,
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.center_focus_strong_outlined, size: 18, color: colors.accent),
              const SizedBox(width: 6),
              Text(
                'Recentrer',
                style: TextStyle(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barre du bas listant les personnes rattachées à la famille mais sans lien
/// d'arbre (ni parent, ni conjoint, ni enfant connu dans la vue).
class _UnlinkedBar extends StatelessWidget {
  final List<TreeNodeDto> people;
  // Hauteur de la nav flottante : le fond descend jusqu'en bas (derrière elle),
  // mais le contenu reste au-dessus grâce à ce padding.
  final double bottomInset;
  const _UnlinkedBar({required this.people, this.bottomInset = 0});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outline)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, -2)),
        ],
      ),
      padding: EdgeInsets.fromLTRB(14, 8, 14, 12 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sans lien dans l’arbre',
            style: TextStyle(
              color: colors.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: people.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final p = people[i].person;
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => context.push(AppRoutes.person(p.id)),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                    decoration: BoxDecoration(
                      color: colors.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: colors.outline),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PersonAvatar(person: p, radius: 13),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.isDeceased ? '✝ ${p.firstName}' : p.firstName,
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 12.5,
                                height: 1.1,
                              ),
                            ),
                            Text(
                              p.relationLabel,
                              style: TextStyle(color: colors.textMuted, fontSize: 10.5, height: 1.1),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
