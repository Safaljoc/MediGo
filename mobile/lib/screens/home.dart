import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/device_location.dart';
import '../services/journey_notifications.dart';
import '../widgets/dashboard_card.dart';
import '../widgets/incident_map.dart';
import 'clients_screen.dart';

part 'account.part.dart';
part 'notifications.part.dart';
part 'requester.part.dart';
part 'driver.part.dart';
part 'hospitals.part.dart';
part 'journey.part.dart';
part 'shared_widgets.part.dart';

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  static const activeRequestStatuses = [
    'requested',
    'accepted',
    'arrived',
    'transporting',
  ];
  final api = Api();
  final notifications = JourneyNotifications();
  int selectedPage = 0;
  bool showManualCoordinates = false;
  bool showHistory = false;
  final dashboardScroll = ScrollController(keepScrollOffset: false);
  final accountErrors = <String, String>{};
  String? offerHint;

  void updateView(VoidCallback change) => setState(change);
  Map<String, dynamic>? user;
  List<dynamic> requests = [], offers = [], hospitals = [];
  final name = TextEditingController(),
      email = TextEditingController(),
      password = TextEditingController(),
      phone = TextEditingController();
  final lat = TextEditingController(),
      lng = TextEditingController(),
      landmark = TextEditingController(),
      notes = TextEditingController(),
      services = TextEditingController(),
      beds = TextEditingController(),
      hospitalName = TextEditingController(),
      hospitalPhone = TextEditingController();
  String selectedRole = 'requester';
  bool register = false, busy = false, available = false;
  String? error;
  Timer? timer;
  String? sharingIncident;
  bool sharingLocation = false;
  String? trackingError;
  bool availabilityEdited = false;
  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    await action(() async {
      await api.init();
      if (api.token != null) await refresh();
    });
    if (!mounted) return;
    timer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          user == null ||
          busy) {
        return;
      }
      unawaited(action(refresh, background: true));
      unawaited(shareLocation());
    });
  }

  Future<void> shareLocation() async {
    final incident = sharingIncident;
    if (incident == null || sharingLocation) return;
    sharingLocation = true;
    try {
      final position = await currentPosition(prompt: false);
      if (!mounted ||
          sharingIncident != incident ||
          WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      await api.call('POST', '/requests/$incident/location', {
        'coordinates': [position.longitude, position.latitude],
      });
      if (mounted && sharingIncident == incident) {
        setState(() => trackingError = null);
      }
    } catch (e) {
      if (mounted && sharingIncident == incident) {
        setState(() => trackingError = 'Location update failed. $e');
      }
    } finally {
      sharingLocation = false;
    }
  }

  void endSession() {
    user = null;
    selectedPage = 0;
    showManualCoordinates = false;
    showHistory = false;
    accountErrors.clear();
    offerHint = null;
    notifications.clear();
    sharingIncident = null;
    trackingError = null;
    available = false;
    availabilityEdited = false;
    requests = [];
    offers = [];
    hospitals = [];
    for (final controller in [
      password,
      lat,
      lng,
      landmark,
      notes,
      services,
      beds,
      hospitalName,
      hospitalPhone,
    ]) {
      controller.clear();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    dashboardScroll.dispose();
    for (final c in [
      name,
      email,
      password,
      phone,
      lat,
      lng,
      landmark,
      notes,
      services,
      beds,
      hospitalName,
      hospitalPhone,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> action(
    Future<void> Function() task, {
    bool background = false,
  }) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await task();
    } on ApiException catch (e) {
      if (e.statusCode == 401 && api.token != null) {
        if (mounted) endSession();
        try {
          await api.logout();
        } catch (_) {
          // The in-memory session has already been cleared.
        }
      }
      error = e.message;
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (!background && error != null && dashboardScroll.hasClients) {
          dashboardScroll.jumpTo(0);
        }
      }
    }
  }

  Future<void> refresh() async {
    final profile = await api.call('GET', '/me');
    if (!mounted) return;
    user = Map<String, dynamic>.from(profile);
    if (user!['role'] == 'hospital') {
      if (user!['approved'] == true) {
        final h = await api.call('GET', '/hospital');
        if (mounted && h != null && hospitalName.text.isEmpty) {
          hospitalName.text = h['name'];
          hospitalPhone.text = h['phone'];
          lat.text = h['location']['coordinates'][1].toString();
          lng.text = h['location']['coordinates'][0].toString();
          beds.text = h['beds']?.toString() ?? '';
          services.text = (h['services'] as List).join(',');
        }
      }
    } else {
      requests = await api.call('GET', '/requests');
      if (user!['role'] == 'driver' && user!['approved'] == true) {
        if (!availabilityEdited) available = user!['available'] == true;
        final result = await api.call('GET', '/offers?details=1');
        if (result is Map) {
          offers = List<dynamic>.from(result['offers'] as List);
          offerHint = result['message'] as String?;
        } else {
          offers = List<dynamic>.from(result as List);
        }
        if (!requests.any(
          (r) =>
              r['_id'] == sharingIncident &&
              ['accepted', 'arrived', 'transporting'].contains(r['status']),
        )) {
          sharingIncident = null;
          trackingError = null;
        }
      }
    }
    if (!mounted) return;
    final notices = notifications.update(
      role: user!['role'] as String,
      requests: requests,
      offers: offers,
    );
    if (notices.isNotEmpty && selectedPage != 1) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(notices.last.title),
          action: SnackBarAction(label: 'View', onPressed: () => selectPage(1)),
        ),
      );
    }
    if (selectedPage == 1) notifications.unread = 0;
  }

  void selectPage(int index) {
    if (!mounted || user == null) return;
    setState(() {
      selectedPage = index;
      if (index == 1) notifications.unread = 0;
      if (dashboardScroll.hasClients) dashboardScroll.jumpTo(0);
    });
  }

  List<double> coordinates() {
    final x = double.tryParse(lng.text), y = double.tryParse(lat.text);
    if (x == null ||
        y == null ||
        !x.isFinite ||
        !y.isFinite ||
        x.abs() > 180 ||
        y.abs() > 90)
      throw Exception('Enter a valid pickup latitude and longitude');
    return [x, y];
  }

  List<String> selectedServices() => services.text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  Future<void> gps() async {
    final pos = await currentPosition(prompt: true);
    if (!mounted) return;
    lat.text = pos.latitude.toStringAsFixed(6);
    lng.text = pos.longitude.toStringAsFixed(6);
    if (pos.isMocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This device supplied a simulated location. Confirm the pin before continuing.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('MediGO'),
      actions: [
        if (user != null)
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: busy ? null : () => action(refresh),
          ),
        if (user != null)
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => action(() async {
              await api.logout();
              if (mounted) endSession();
            }),
          ),
      ],
    ),
    body: SafeArea(
      child: ListView(
        controller: dashboardScroll,
        padding: const EdgeInsets.all(16),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          ...switch (selectedPage) {
            _ when user == null => login(),
            1 => notificationsPanel(),
            2 => profilePanel(),
            _ => dashboard(),
          },
        ],
      ),
    ),
    bottomNavigationBar: user == null
        ? null
        : NavigationBar(
            selectedIndex: selectedPage,
            onDestinationSelected: selectPage,
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.space_dashboard_outlined),
                label: 'Dashboard',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: notifications.unread > 0,
                  label: Text('${notifications.unread}'),
                  child: const Icon(Icons.notifications_outlined),
                ),
                label: 'Updates',
              ),
              const NavigationDestination(
                icon: Icon(Icons.person_outline),
                label: 'Account',
              ),
            ],
          ),
  );
  List<Widget> dashboard() => [
    dashboardHeader(),
    if (user!['role'] != 'requester' && user!['approved'] != true)
      const Text(
        'Your provider account is pending verification. Contact the project operator.',
      ),
    if (user!['role'] != 'hospital')
      ...requests
          .where(
            (request) => const [
              'requested',
              'accepted',
              'arrived',
              'transporting',
            ].contains(request['status']),
          )
          .map(requestCard),
    if (user!['role'] == 'requester' &&
        !requests.any((r) => activeRequestStatuses.contains(r['status'])))
      ...requester(),
    if (user!['role'] == 'driver' && user!['approved'] == true) ...driver(),
    if (user!['role'] == 'hospital' && user!['approved'] == true) ...hospital(),
    if (user!['role'] != 'hospital' &&
        requests.any(
          (request) =>
              const ['completed', 'cancelled'].contains(request['status']),
        ))
      TextButton.icon(
        onPressed: () => updateView(() => showHistory = !showHistory),
        icon: Icon(showHistory ? Icons.expand_less : Icons.expand_more),
        label: Text(
          showHistory ? 'Hide request history' : 'Show request history',
        ),
      ),
    if (showHistory)
      ...requests
          .where((r) => const ['completed', 'cancelled'].contains(r['status']))
          .map(requestCard),
  ];

  Widget dashboardHeader() {
    final roleTitle = switch (user!['role']) {
      'driver' => 'Driver dashboard',
      'hospital' => 'Hospital dashboard',
      _ => 'Requester dashboard',
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xff0b354e), Color(0xff087f86)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            roleTitle,
            style: const TextStyle(
              color: Color(0xffbfeee9),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Hello, ${user!['name']}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> profilePanel() => [
    DashboardCard(
      title: 'Account',
      icon: Icons.person_outline,
      children: [
        Text(user!['name'].toString()),
        Text(user!['email'].toString()),
      ],
    ),
    if (user!['role'] != 'requester' && user!['approved'] == true)
      button('View clients', () async {
        // Release the dashboard action before navigating.
        unawaited(
          Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => ClientsScreen(api: api)),
          ),
        );
      }),
    button('Delete my account', () async {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Delete account?'),
          content: const Text(
            'Your account and requester history will be deleted. Active journeys must finish first.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Keep account'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await api.call('DELETE', '/me');
        await api.logout();
        if (mounted) endSession();
      }
    }),
  ];
}
