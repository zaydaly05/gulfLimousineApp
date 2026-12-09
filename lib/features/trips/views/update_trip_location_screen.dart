import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_map.dart';
import '../../../data/models/geo_location.dart';
import '../view_models/trip_live_view_model.dart';
import 'map_location_picker.dart';

class UpdateTripLocationScreen extends StatelessWidget {
  final String bookingId;
  final Map<String, dynamic> bookingData;

  const UpdateTripLocationScreen({
    super.key,
    required this.bookingId,
    required this.bookingData,
  });

  Future<void> _setLocation(
    BuildContext context,
    TripLiveViewModel vm,
    LatLng point,
  ) async {
    await vm.moveCarTo(point.latitude, point.longitude);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showInfo(tr('liveLocationUpdated'));
  }

  Future<void> _simulateTowardPickup(
    BuildContext context,
    TripLiveViewModel vm,
  ) async {
    await vm.stepTowardPickup();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showInfo(tr('simulatedMoveTowardPickup'));
  }

  @override
  Widget build(BuildContext context) {
    return ViewModelBuilder<TripLiveViewModel>(
      create: () =>
          TripLiveViewModel(bookingId: bookingId, initial: bookingData),
      builder: (context, vm) => _page(context, vm),
    );
  }

  Widget _page(BuildContext context, TripLiveViewModel vm) {
    final pickup = vm.pickup;
    final initial = pickup != null
        ? LatLng(pickup.lat, pickup.lng)
        : kCairoLatLng;
    final live = vm.liveLocation;
    final center = live.isValid ? LatLng(live.lat, live.lng) : initial;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(tr('updateLiveLocation2')),
        backgroundColor: Colors.black,
      ),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: 13,
                interactionOptions: kAppMapInteraction,
                onTap: (_, point) => _setLocation(context, vm, point),
              ),
              children: [
                const AppTileLayer(),
                MarkerLayer(
                  markers: [
                    if (live.isValid)
                      Marker(
                        point: LatLng(live.lat, live.lng),
                        width: 48,
                        height: 48,
                        child: const Icon(
                          Icons.directions_car,
                          color: Colors.green,
                          size: 40,
                        ),
                      ),
                    if (pickup != null)
                      Marker(
                        point: LatLng(pickup.lat, pickup.lng),
                        width: 44,
                        height: 44,
                        // The pin's tip, not its middle, marks the spot.
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.place,
                          color: AppTheme.accent,
                          size: 40,
                        ),
                      ),
                  ],
                ),
                AppMapControls(
                  fitPoints: [
                    if (live.isValid) LatLng(live.lat, live.lng),
                    if (pickup != null) LatLng(pickup.lat, pickup.lng),
                  ],
                ),
                const AppMapAttribution(),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    tr('tapTheMapToSet'),
                    style: TextStyle(color: Colors.white70),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final loc = await Navigator.push<GeoLocation>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MapLocationPicker(
                                  title: tr('setCarLocation'),
                                ),
                              ),
                            );
                            if (loc == null || !context.mounted) return;
                            await _setLocation(
                              context,
                              vm,
                              LatLng(loc.lat, loc.lng),
                            );
                          },
                          child: Text(tr('pickOnFullMap')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _simulateTowardPickup(context, vm),
                          child: Text(tr('simulateMove')),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
