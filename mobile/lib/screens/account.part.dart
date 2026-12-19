part of 'home.dart';

extension AccountPanel on _HomeState {
  Widget accountField(
    String key,
    String label,
    TextEditingController controller, {
    bool secret = false,
    TextInputType? keyboard,
  }) => field(
    label,
    controller,
    secret: secret,
    keyboard: keyboard,
    errorText: accountErrors[key],
    onChanged: (value) {
      if (accountErrors.containsKey(key)) {
        updateView(() => accountErrors.remove(key));
      }
    },
  );

  List<Widget> login() => [
    const SizedBox(height: 20),
    DashboardCard(
      title: register ? 'Create your account' : 'Sign in to MediGO',
      icon: Icons.medical_services_outlined,
      subtitle: 'Ambulance coordination',
      children: [
        if (register) accountField('name', 'Full name', name),
        accountField(
          'email',
          'Email',
          email,
          keyboard: TextInputType.emailAddress,
        ),
        accountField(
          'password',
          register ? 'Password (minimum 10 characters)' : 'Password',
          password,
          secret: true,
        ),
        if (register)
          accountField('phone', 'Phone', phone, keyboard: TextInputType.phone),
        if (register)
          DropdownButton<String>(
            value: selectedRole,
            items: ['requester', 'driver', 'hospital']
                .map((role) => DropdownMenuItem(value: role, child: Text(role)))
                .toList(),
            onChanged: busy
                ? null
                : (role) => updateView(() => selectedRole = role!),
          ),
        button(register ? 'Create account' : 'Log in', submitAccount),
        TextButton(
          onPressed: busy
              ? null
              : () => updateView(() {
                  register = !register;
                  accountErrors.clear();
                  error = null;
                }),
          child: Text(
            register ? 'Already have an account? Log in' : 'Create an account',
          ),
        ),
      ],
    ),
  ];

  Future<void> submitAccount() async {
    accountErrors.clear();
    final emailText = email.text.trim();
    final nameText = name.text.trim();
    final phoneText = phone.text.trim();
    final passwordText = password.text;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(emailText)) {
      accountErrors['email'] = 'Enter a valid email address.';
    }
    if (passwordText.isEmpty) {
      accountErrors['password'] = 'Enter your password.';
    }
    if (register) {
      if (nameText.length < 2 || nameText.length > 80) {
        accountErrors['name'] = 'Enter a name between 2 and 80 characters.';
      }
      if (phoneText.length < 5 || phoneText.length > 30) {
        accountErrors['phone'] =
            'Enter a phone number between 5 and 30 characters.';
      }
      if (passwordText.length < 10 || utf8.encode(passwordText).length > 72) {
        accountErrors['password'] =
            'Use at least 10 characters and no more than 72 bytes.';
      }
    }
    if (accountErrors.isNotEmpty) return;

    final dynamic data;
    try {
      data = await api.call(
        'POST',
        register ? '/auth/register' : '/auth/login',
        {
          'email': emailText,
          'password': passwordText,
          if (register) 'name': nameText,
          if (register) 'phone': phoneText,
          if (register) 'role': selectedRole,
        },
      );
    } on ApiException catch (e) {
      if (register && e.statusCode == 409 && e.message.contains('email')) {
        accountErrors['email'] =
            'This email is already registered. Log in instead.';
        return;
      }
      rethrow;
    }
    await api.save(data['token']);
    if (!mounted) return;
    user = Map<String, dynamic>.from(data['user']);
    password.clear();
    await refresh();
  }
}
