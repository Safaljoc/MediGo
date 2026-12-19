import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

LatLng mapPoint(List<dynamic> coordinates) => LatLng(
  (coordinates[1] as num).toDouble(),
  (coordinates[0] as num).toDouble(),
);

class IncidentMap extends StatefulWidget {
  const IncidentMap({
    super.key,
    this.pickup,
    this.ambulance,
    this.onSelectPickup,
  });

  final LatLng? pickup;
  final LatLng? ambulance;
  final ValueChanged<LatLng>? onSelectPickup;

  @override
  State<IncidentMap> createState() => _IncidentMapState();
}

class _IncidentMapState extends State<IncidentMap> {
  final controller = MapController();
  bool mapReady = false;

  @override
  void didUpdateWidget(covariant IncidentMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final pickup = widget.pickup;
    if (pickup == null || oldWidget.pickup == pickup) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && mapReady && widget.pickup == pickup) {
        controller.move(pickup, 15);
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pin = widget.pickup;
    final driver = widget.ambulance;
    const kathmandu = LatLng(27.7172, 85.3240);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 255,
        child: FlutterMap(
          mapController: controller,
          options: MapOptions(
            initialCenter: pin ?? kathmandu,
            initialZoom: pin == null ? 12 : 15,
            initialCameraFit: pin != null && driver != null && pin != driver
                ? CameraFit.bounds(
                    bounds: LatLngBounds.fromPoints([pin, driver]),
                    padding: const EdgeInsets.all(44),
                    maxZoom: 15,
                  )
                : null,
            onMapReady: () => mapReady = true,
            onTap: widget.onSelectPickup == null
                ? null
                : (position, point) => widget.onSelectPickup!(point),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'np.medigo.medigo',
              maxNativeZoom: 19,
            ),
            MarkerLayer(
              markers: [
                if (pin != null)
                  Marker(
                    point: pin,
                    width: 42,
                    height: 42,
                    child: const Tooltip(
                      message: 'Pickup location',
                      child: Icon(
                        Icons.location_on,
                        color: Color(0xffd12a42),
                        size: 38,
                      ),
                    ),
                  ),
                if (driver != null)
                  Marker(
                    point: driver,
                    width: 40,
                    height: 40,
                    child: const Tooltip(
                      message: 'Last reported driver location',
                      child: CircleAvatar(
                        backgroundColor: Color(0xff006d75),
                        child: Icon(
                          Icons.local_shipping_outlined,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            SimpleAttributionWidget(
              source: const Text('OpenStreetMap contributors'),
              onTap: () {
                launchUrl(
                  Uri.https('www.openstreetmap.org', '/copyright'),
                  mode: LaunchMode.externalApplication,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
