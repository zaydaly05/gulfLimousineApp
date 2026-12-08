import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../data/models/geo_location.dart';
import 'map_location_picker.dart';
import '../../../core/widgets/app_map.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/l10n/locale_service.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../data/booking_repository.dart';
import '../services/trip_service.dart';

class UpdateTripLocationScreen extends StatelessWidget {
  final String bookingId;
  final Map<String, dynamic> bookingData;

  const UpdateTripLocationScreen({
    super.key,
    required this.bookingId,
    required this.bookingData,
  });

  Future<void> _setLocation(BuildContext context, LatLng point) async {
    await TripService.updateLiveLocation(
      bookingId: bookingId,
      lat: point.latitude,
      lng: point.longitude,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showInfo(tr('liveLocationUpdated'));
  }

  Future<void> _simulateTowardPickup(BuildContext context) async {
    final pickup = GeoLocation.tryParse(bookingData['pickupLocation']);
    final liveMap = bookingData['liveLocation'] is Map
        ? Map<String, dynamic>.from(bookingData['liveLocation'] as Map)
        : null;
    final live = LiveLocation.fromMap(liveMap);

    double lat;
    double lng;
    if (live.isValid) {
      final targetLat = pickup?.lat ?? GeoLocation.cairoLat;
      final targetLng = pickup?.lng ?? GeoLocation.cairoLng;
      lat = live.lat + (targetLat - live.lat) * 0.25;
      lng = live.lng + (targetLng - live.lng) * 0.25;
    } else if (pickup != null) {
      lat = pickup.lat - 0.02;
      lng = pickup.lng - 0.02;
    } else {
      lat = 30.03;
      lng = 31.22;
    }

    await TripService.updateLiveLocation(
      bookingId: bookingId,
      lat: lat,
      lng: lng,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showInfo(tr('simulatedMoveTowardPickup'));
  }

  @override
  Widget build(BuildContext context) {
    final pickup = GeoLocation.tryParse(bookingData['pickupLocation']);
    final initial = pickup != null
        ? LatLng(pickup.lat, pickup.lng)
        : kCairoLatLng;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(tr('updateLiveLocation2')),
        backgroundColor: Colors.black,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: BookingRepository.instance.watchOne(bookingId),
              builder: (context, snapshot) {
                final data =
                    snapshot.data?.data() as Map<String, dynamic>? ??
                    bookingData;
                final live = LiveLocation.fromMap(
                  data['liveLocation'] is Map
                      ? Map<String, dynamic>.from(data['liveLocation'] as Map)
                      : null,
                );
                final center = live.isValid
                    ? LatLng(live.lat, live.lng)
                    : initial;

                return FlutterMap(
                  options: MapOptions(
                    initialCenter: center,
                    initialZoom: 13,
                    interactionOptions: kAppMapInteraction,
                    onTap: (_, point) => _setLocation(context, point),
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
                );
              },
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
                              LatLng(loc.lat, loc.lng),
                            );
                          },
                          child: Text(tr('pickOnFullMap')),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _simulateTowardPickup(context),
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
