import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/mvvm/view_model_builder.dart';
import '../../../core/services/whatsapp_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/app_map.dart';
import '../../../data/models/geo_location.dart';
import '../../bookings/views/edit_booking_screen.dart';
import '../models/active_trip.dart';
import '../view_models/security_hub_view_model.dart';

/// Admin: live map of trips on the road, with the engine kill-switch.
class AdminSecurityHub extends StatefulWidget {
  const AdminSecurityHub({super.key});

  @override
  State<AdminSecurityHub> createState() => _AdminSecurityHubState();
}

class _AdminSecurityHubState extends State<AdminSecurityHub> {
  final MapController _mapController = MapController();

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('securityAntiTheftHub')),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: ViewModelBuilder<SecurityHubViewModel>(
        create: SecurityHubViewModel.new,
        builder: (context, vm) {
          if (vm.error != null) return ErrorView(error: vm.error);
          if (vm.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final markers = <Marker>[];
          for (final trip in vm.trips) {
            final pos = trip.position;
            final carName = trip.carName;

            if (pos != null) {
              final isImmobilized = trip.isImmobilized;

              markers.add(
                Marker(
                  point: pos,
                  width: 120,
                  height: 110,
                  child: Semantics(
                    button: true,
                    label: carName,
                    // State is spoken and shown by icon shape, not colour.
                    value: isImmobilized ? tr('nImmobilized') : tr('active'),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _showBookingDetails(vm, trip),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              carName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          Icon(
                            isImmobilized
                                ? Icons.no_crash
                                : Icons.directions_car,
                            color: isImmobilized ? Colors.red : Colors.green,
                            size: 40,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
          }

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: const MapOptions(
                  initialCenter: kCairoLatLng,
                  initialZoom: 10,
                  interactionOptions: kAppMapInteraction,
                ),
                children: [
                  const AppTileLayer(),
                  // The safe zone sits under the cars, not over them.
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: kCairoLatLng,
                        radius: GeoLocation.geofenceRadiusKm * 1000,
                        useRadiusInMeter: true,
                        color: Colors.blue.withValues(alpha: 0.1),
                        borderColor: Colors.blue,
                        borderStrokeWidth: 2,
                      ),
                    ],
                  ),
                  MarkerLayer(markers: markers),
                  AppMapControls(fitPoints: [for (final m in markers) m.point]),
                  const AppMapAttribution(),
                ],
              ),
              Positioned(
                top: 16,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Text(
                    tr(
                      'monitoringActiveTripsSafeZone',
                      args: {'length': '${vm.trips.length}'},
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showBookingDetails(SecurityHubViewModel vm, ActiveTrip trip) {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    unawaited(
      showModalBottomSheet(
        context: context,
        builder: (sheetContext) {
          final isImmobilized = trip.isImmobilized;

          return Container(
            padding: const EdgeInsets.all(20).withSafeBottom(sheetContext),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  trip.carName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  tr('customer2', args: {'customerName': trip.customerName}),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (trip.phone.isNotEmpty)
                      IconButton(
                        tooltip: tr('whatsappCustomer'),
                        icon: const Icon(
                          Icons.chat_bubble_outline,
                          color: AppTheme.whatsApp,
                        ),
                        onPressed: () => WhatsAppService.messageCustomer(
                          phone: trip.phone,
                          customerName: trip.customerName,
                          bookingId: trip.id,
                        ),
                      ),
                    ElevatedButton.icon(
                      onPressed: () {
                        navigator.pop();
                        navigator.push(
                          MaterialPageRoute(
                            builder: (_) => EditBookingScreen(
                              bookingId: trip.id,
                              bookingData: trip.data,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.edit),
                      label: Text(tr('manage')),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isImmobilized
                            ? Colors.green
                            : Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        try {
                          await vm.toggleEngine(trip);
                        } catch (e) {
                          messenger.showError(e);
                        }
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                      },
                      icon: Icon(isImmobilized ? Icons.lock_open : Icons.lock),
                      label: Text(
                        isImmobilized
                            ? tr('restoreEngine')
                            : tr('engineKillSwitch'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
