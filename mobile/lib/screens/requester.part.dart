part of 'home.dart';

extension RequesterPanel on _HomeState {
  List<Widget> requester() => [
    DashboardCard(
      title: 'Pickup location',
      icon: Icons.place_outlined,
      children: [pickupMap(), ...locationFields()],
    ),
    DashboardCard(
      title: 'Request details',
      icon: Icons.medical_services_outlined,
      children: [
        field('Pickup landmark', landmark),
        field('Brief information (optional)', notes),
        field('Relevant hospital services, separated by commas', services),
        button('View hospitals near pickup', loadHospitals),
      ],
    ),
    ...hospitalCards(),
    const Text(
      'Check your pickup coordinates before requesting. This app connects participating providers; availability is not guaranteed.',
    ),
    button('EMERGENCY — Request ambulance', () async {
      final c = coordinates();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Confirm pickup'),
          content: Text(
            'Latitude ${c[1]}, longitude ${c[0]}\n${landmark.text}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Edit'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Send request'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        final created = await api.call('POST', '/requests', {
          'coordinates': c,
          'landmark': landmark.text,
          'notes': notes.text,
          'services': selectedServices(),
        });
        if (!mounted) return;
        updateView(() {
          requests = [
            created,
            ...requests.where((r) => r['_id'] != created['_id']),
          ];
          if (dashboardScroll.hasClients) dashboardScroll.jumpTo(0);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request sent. Looking for a driver.')),
        );
        await refresh();
      }
    }, emergency: true),
  ];
  Widget pickupMap({String label = 'pickup'}) => ListenableBuilder(
    listenable: Listenable.merge([lat, lng]),
    builder: (context, _) {
      final x = double.tryParse(lng.text);
      final y = double.tryParse(lat.text);
      final valid =
          x != null &&
          y != null &&
          x.isFinite &&
          y.isFinite &&
          x.abs() <= 180 &&
          y.abs() <= 90;
      final pickup = valid ? mapPoint([x, y]) : null;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            pickup == null
                ? 'Map centered on Kathmandu. Use GPS or tap to set the $label location.'
                : 'Tap the map to adjust the $label location.',
          ),
          IncidentMap(
            pickup: pickup,
            onSelectPickup: busy
                ? null
                : (point) {
                    lat.text = point.latitude.toStringAsFixed(6);
                    lng.text = point.longitude.toStringAsFixed(6);
                  },
          ),
        ],
      );
    },
  );
}
