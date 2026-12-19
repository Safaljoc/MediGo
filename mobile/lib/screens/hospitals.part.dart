part of 'home.dart';

extension HospitalsPanel on _HomeState {
  List<Widget> hospital() => [
    DashboardCard(
      title: 'Hospital profile',
      icon: Icons.local_hospital_outlined,
      children: [
        field('Hospital name', hospitalName),
        field('Hospital phone', hospitalPhone),
        pickupMap(label: 'hospital'),
        ...locationFields(),
      ],
    ),
    DashboardCard(
      title: 'Beds and services',
      icon: Icons.bed_outlined,
      children: [
        field(
          'Reported available beds (blank = unknown)',
          beds,
          keyboard: TextInputType.number,
        ),
        field('Available services, separated by commas', services),
        button('Update hospital information', () async {
          final count = beds.text.trim().isEmpty
              ? null
              : int.tryParse(beds.text);
          if (beds.text.trim().isNotEmpty && count == null)
            throw Exception('Beds must be a whole number');
          await api.call('PUT', '/hospital', {
            'name': hospitalName.text.trim(),
            'phone': hospitalPhone.text.trim(),
            'coordinates': coordinates(),
            'beds': count,
            'services': selectedServices(),
          });
          await refresh();
        }),
      ],
    ),
  ];
  Future<void> loadHospitals() async {
    final c = coordinates();
    hospitals = await api.call(
      'GET',
      '/hospitals?lng=${c[0]}&lat=${c[1]}&services=${Uri.encodeComponent(selectedServices().join(','))}',
    );
  }

  List<Widget> hospitalCards() => hospitals
      .map(
        (h) => Card(
          color: const Color(0xffddf5e8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${h['name']} — ${h['distanceKm']} km'),
                Text('Beds: ${h['beds'] ?? 'Unknown'} | Score: ${h['score']}'),
                Text('Services: ${(h['services'] as List).join(', ')}'),
                Text(
                  'Updated: ${h['updatedAt']} ${h['stale'] == true ? '(STALE)' : ''}',
                ),
                Text('Score components: ${h['explanation']}'),
                Text(h['warning']),
                button('Call hospital', () async => open('tel:${h['phone']}')),
              ],
            ),
          ),
        ),
      )
      .toList();
}
