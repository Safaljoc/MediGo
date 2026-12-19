part of 'home.dart';

extension SharedWidgetsPanel on _HomeState {
  Widget field(
    String label,
    TextEditingController c, {
    bool secret = false,
    TextInputType? keyboard,
    String? errorText,
    ValueChanged<String>? onChanged,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: TextField(
      controller: c,
      obscureText: secret,
      keyboardType: keyboard,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        errorText: errorText,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
      ),
    ),
  );
  Widget button(
    String label,
    Future<void> Function() f, {
    bool emergency = false,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: FilledButton(
      style: emergency
          ? FilledButton.styleFrom(backgroundColor: Colors.red)
          : null,
      onPressed: busy ? null : () => action(f),
      child: Text(label),
    ),
  );
  List<Widget> locationFields() => [
    const SizedBox(height: 8),
    button('Use my GPS location', gps),
    TextButton.icon(
      onPressed: () =>
          updateView(() => showManualCoordinates = !showManualCoordinates),
      icon: Icon(showManualCoordinates ? Icons.expand_less : Icons.expand_more),
      label: Text(
        showManualCoordinates
            ? 'Hide manual coordinates'
            : 'Enter coordinates manually',
      ),
    ),
    if (showManualCoordinates) ...[
      field(
        'Latitude',
        lat,
        keyboard: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
      ),
      field(
        'Longitude',
        lng,
        keyboard: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
      ),
    ],
  ];
}
