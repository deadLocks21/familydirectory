import 'package:family_directory/core/application/dtos/map_marker.dto.dart';
import 'package:family_directory/infrastructure/api/providers/data.providers.dart';
import 'package:family_directory/infrastructure/providers/app.providers.dart';
import 'package:family_directory/ui/pages/map/residents_sheet.dart';
import 'package:family_directory/ui/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mb;

/// Carte des foyers visibles (BRIEF §5.4). Un cercle par foyer. Sans token Mapbox
/// (mode démo), on affiche une liste de repli des foyers localisés.
class MapPage extends ConsumerWidget {
  const MapPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(egocentricViewProvider);
    final service = ref.watch(directoryServiceProvider);
    final token = ref.watch(mapboxTokenProvider);

    return viewAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
      data: (view) {
        final markers = service.mapMarkers(view);
        if (markers.isEmpty) {
          return const Center(child: Text('Aucun foyer localisé visible.'));
        }
        if (token.isEmpty) {
          return _FallbackList(markers: markers);
        }
        return _MapboxView(markers: markers);
      },
    );
  }
}

class _MapboxView extends StatefulWidget {
  final List<MapMarkerDto> markers;
  const _MapboxView({required this.markers});

  @override
  State<_MapboxView> createState() => _MapboxViewState();
}

class _MapboxViewState extends State<_MapboxView> {
  /// Retrouve le foyer correspondant à un cercle tapé (id de l'annotation → marqueur).
  final Map<String, MapMarkerDto> _markersById = {};

  Future<void> _onMapCreated(mb.MapboxMap map) async {
    // Verrouille l'orientation : pas de rotation par geste ni via la boussole.
    await map.gestures.updateSettings(
      mb.GesturesSettings(rotateEnabled: false, pitchEnabled: false),
    );
    // Masque la boussole (sans rotation possible, elle n'a plus d'utilité).
    await map.compass.updateSettings(mb.CompassSettings(enabled: false));
    // Masque la barre d'échelle.
    await map.scaleBar.updateSettings(mb.ScaleBarSettings(enabled: false));

    final manager = await map.annotations.createCircleAnnotationManager();
    final created = await manager.createMulti([
      for (final m in widget.markers)
        mb.CircleAnnotationOptions(
          geometry: mb.Point(coordinates: mb.Position(m.longitude, m.latitude)),
          circleRadius: 9,
          circleColor: 0xFF5B8267,
          circleStrokeWidth: 2,
          circleStrokeColor: 0xFFFFFFFF,
        ),
    ]);

    // createMulti conserve l'ordre des marqueurs → on relie chaque cercle à son foyer.
    for (var i = 0; i < created.length; i++) {
      final annotation = created[i];
      if (annotation != null) _markersById[annotation.id] = widget.markers[i];
    }

    manager.addOnCircleAnnotationClickListener(
      _CircleClickListener((annotation) {
        final marker = _markersById[annotation.id];
        if (marker != null && mounted) showResidentsSheet(context, marker);
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.markers.first;
    return mb.MapWidget(
      key: const ValueKey('tribu-map'),
      // ignore: deprecated_member_use
      cameraOptions: mb.CameraOptions(
        center: mb.Point(coordinates: mb.Position(first.longitude, first.latitude)),
        zoom: 4.5,
      ),
      onMapCreated: _onMapCreated,
    );
  }
}

class _CircleClickListener extends mb.OnCircleAnnotationClickListener {
  final void Function(mb.CircleAnnotation annotation) onClick;
  _CircleClickListener(this.onClick);

  @override
  void onCircleAnnotationClick(mb.CircleAnnotation annotation) => onClick(annotation);
}

class _FallbackList extends StatelessWidget {
  final List<MapMarkerDto> markers;
  const _FallbackList({required this.markers});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: markers.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Carte Mapbox indisponible (mode démo). Foyers localisés :',
              style: TextStyle(color: colors.textMuted, fontSize: 13),
            ),
          );
        }
        final m = markers[i - 1];
        return Card(
          color: colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.outline),
          ),
          child: ListTile(
            leading: Icon(Icons.home_outlined, color: colors.accent),
            title: Text(m.city),
            subtitle: Text(
              '${m.residents.length} habitant(s)'
              '${m.isApproximate ? ' · approx. centre-ville' : ''}',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showResidentsSheet(context, m),
          ),
        );
      },
    );
  }
}
