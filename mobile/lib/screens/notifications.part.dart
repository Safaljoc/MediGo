part of 'home.dart';

extension NotificationsPanel on _HomeState {
  List<Widget> notificationsPanel() => [
    DashboardCard(
      title: 'Notifications',
      icon: Icons.notifications_outlined,
      children: [
        if (notifications.notices.isEmpty)
          const Text('You have no new request or journey updates.'),
        ...notifications.notices.map(
          (notice) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.notifications_active_outlined),
            title: Text(notice.title),
            subtitle: Text(notice.message),
            trailing: Text(
              MaterialLocalizations.of(context)
                  .formatTimeOfDay(TimeOfDay.fromDateTime(notice.receivedAt)),
            ),
          ),
        ),
      ],
    ),
  ];
}
