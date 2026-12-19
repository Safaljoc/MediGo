class JourneyNotice {
  JourneyNotice(this.title, this.message) : receivedAt = DateTime.now();

  final String title;
  final String message;
  final DateTime receivedAt;
}

class JourneyNotifications {
  final _statuses = <String, String>{};
  final _seenOffers = <String>{};
  final notices = <JourneyNotice>[];
  int unread = 0;

  List<JourneyNotice> update({
    required String role,
    required List<dynamic> requests,
    required List<dynamic> offers,
  }) {
    final added = <JourneyNotice>[];
    if (role == 'requester') {
      for (final request in requests.reversed) {
        final id = request['_id'] as String;
        final status = request['status'] as String;
        final previous = _statuses[id];
        _statuses[id] = status;
        if (previous == status) continue;
        if (previous == null &&
            (status == 'completed' || status == 'cancelled')) {
          continue;
        }
        final notice = switch (status) {
          'accepted' => JourneyNotice(
            'Driver found',
            'Your driver accepted the request and is heading to your pickup.',
          ),
          'arrived' => JourneyNotice(
            'Ambulance arrived',
            'Your driver marked their arrival at the pickup.',
          ),
          'transporting' => JourneyNotice(
            'Transport started',
            'Your driver marked the trip as transporting.',
          ),
          'completed' => JourneyNotice(
            'Journey completed',
            'Your driver marked the journey as complete.',
          ),
          'cancelled' => JourneyNotice(
            'Request cancelled',
            'The request is closed.',
          ),
          _ => null,
        };
        if (notice != null) added.add(notice);
      }
    }
    if (role == 'driver') {
      for (final offer in offers) {
        if (!_seenOffers.add(offer['_id'] as String)) continue;
        final landmark = offer['landmark']?.toString().trim();
        added.add(
          JourneyNotice(
            'New nearby request',
            landmark == null || landmark.isEmpty
                ? 'Open the driver dashboard to review the pickup.'
                : 'Pickup near $landmark.',
          ),
        );
      }
    }
    notices.insertAll(0, added.reversed);
    if (notices.length > 30) notices.removeRange(30, notices.length);
    unread = (unread + added.length).clamp(0, notices.length).toInt();
    return added;
  }

  void clear() {
    _statuses.clear();
    _seenOffers.clear();
    notices.clear();
    unread = 0;
  }
}
