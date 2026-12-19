part of 'home.dart';

extension JourneyPanel on _HomeState {
  String statusLabel(dynamic status) => switch (status) {
    'requested' => 'Looking for a driver',
    'accepted' => 'Driver heading to pickup',
    'arrived' => 'Ambulance at pickup',
    'transporting' => 'Transport in progress',
    'completed' => 'Journey complete',
    'cancelled' => 'Cancelled',
    _ => 'Status unavailable',
  };

  Widget requestCard(dynamic r) {
    final isDriver = user!['role'] == 'driver';
    final d = r['driver'];
    final owner = r['requester'];
    final status = r['status'];
    final c = r['pickup']['coordinates'];
    final ambulance = r['driverLocation']?['coordinates'];
    final tracking = sharingIncident == r['_id'];
    final updatedAt = DateTime.tryParse(
      r['driverLocationAt']?.toString() ?? '',
    );
    final locationIsOld =
        updatedAt == null ||
        DateTime.now().difference(updatedAt) > const Duration(seconds: 45);
    final next = {
      'accepted': 'arrived',
      'arrived': 'transporting',
      'transporting': 'completed',
    }[status];
    return Card(
      key: ValueKey(r['_id']),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ambulance request',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Chip(label: Text(statusLabel(status))),
            Text('Pickup: ${c[1]}, ${c[0]} — ${r['landmark']}'),
            if (d is Map) Text('Driver: ${d['name']}'),
            if (isDriver) Text('Information: ${r['notes']}'),
            button(
              'Open pickup in Maps',
              () async => open(
                'https://www.google.com/maps/search/?api=1&query=${c[1]},${c[0]}',
              ),
            ),
            if ([
              'requested',
              'accepted',
              'arrived',
              'transporting',
            ].contains(status))
              IncidentMap(
                pickup: mapPoint(c),
                ambulance: ambulance == null ? null : mapPoint(ambulance),
              ),
            if (r['driverLocation'] != null) ...[
              Text(
                'Driver location updated: ${updatedAt?.toLocal() ?? 'Unknown'}',
              ),
              if (next != null && locationIsOld)
                const Text('Showing the last reported ambulance location.'),
              button('Open driver location in Maps', () async {
                final pos = r['driverLocation']['coordinates'];
                await open(
                  'https://www.google.com/maps/search/?api=1&query=${pos[1]},${pos[0]}',
                );
              }),
            ],
            if (!isDriver && d is Map)
              button(
                'Call assigned driver',
                () async => open('tel:${d['phone']}'),
              ),
            if (isDriver && owner is Map)
              button(
                'Call requester',
                () async => open('tel:${owner['phone']}'),
              ),
            if (isDriver && next != null) ...[
              SwitchListTile(
                title: const Text('Share live location'),
                subtitle: const Text('Updates while MediGo is on screen'),
                value: tracking,
                onChanged: busy
                    ? null
                    : (enabled) {
                        if (!enabled) {
                          updateView(() {
                            sharingIncident = null;
                            trackingError = null;
                          });
                          return;
                        }
                        action(() async {
                          final position = await currentPosition(prompt: true);
                          if (!mounted) return;
                          await api.call(
                            'POST',
                            '/requests/${r['_id']}/location',
                            {
                              'coordinates': [
                                position.longitude,
                                position.latitude,
                              ],
                            },
                          );
                          if (!mounted) return;
                          sharingIncident = r['_id'] as String;
                          trackingError = null;
                          await refresh();
                        });
                      },
              ),
              if (tracking && trackingError != null) Text(trackingError!),
              button('Share current GPS location', () async {
                final position = await currentPosition(prompt: true);
                if (!mounted) return;
                await api.call('POST', '/requests/${r['_id']}/location', {
                  'coordinates': [position.longitude, position.latitude],
                });
                await refresh();
              }),
              button('Mark $next', () async {
                await api.call('POST', '/requests/${r['_id']}/status', {
                  'status': next,
                });
                await refresh();
              }),
              button('Rank hospitals near pickup', () async {
                lat.text = c[1].toString();
                lng.text = c[0].toString();
                services.text = (r['services'] as List).join(',');
                await loadHospitals();
              }),
              ...hospitalCards(),
            ],
            if (!isDriver && status == 'requested')
              button('Cancel request', () async {
                await api.call('POST', '/requests/${r['_id']}/status', {
                  'status': 'cancelled',
                });
                await refresh();
              }),
            ...(r['history'] as List).map(
              (h) => Text('${h['status']}: ${h['at']}'),
            ),
          ],
        ),
      ),
    );
  }
}
