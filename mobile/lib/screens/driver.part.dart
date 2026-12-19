part of 'home.dart';

extension DriverPanel on _HomeState {
  List<Widget> driver() => [
    DashboardCard(
      title: 'Availability',
      icon: Icons.local_shipping_outlined,
      subtitle:
          'Set your location and availability to receive nearby requests.',
      children: [
        pickupMap(label: 'driver'),
        ...locationFields(),
        SwitchListTile(
          title: const Text('Available for new requests'),
          value: available,
          onChanged: busy
              ? null
              : (v) => updateView(() {
                  availabilityEdited = true;
                  available = v;
                }),
        ),
        button('Save availability and location', () async {
          await api.call('PUT', '/driver', {
            'available': available,
            'coordinates': coordinates(),
          });
          availabilityEdited = false;
          await refresh();
        }),
      ],
    ),
    DashboardCard(
      title: 'Nearby requests',
      icon: Icons.campaign_outlined,
      children: [
        if (offers.isEmpty)
          Text(
            offerHint ??
                'No available offers. Check your availability and location.',
          ),
      ],
    ),
    ...offers.map(
      (r) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${(r['distanceKm'] as num).toStringAsFixed(1)} km — ${r['landmark']}',
              ),
              button('Accept request', () async {
                await api.call('POST', '/requests/${r['_id']}/accept');
                availabilityEdited = false;
                available = false;
                await refresh();
              }),
            ],
          ),
        ),
      ),
    ),
  ];
}
