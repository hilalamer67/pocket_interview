import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import 'welcome_screen.dart';

/// Opens when an emailed reset link brought the user back (F6-4, AC-3).
/// Returns true once the new password is saved.
Future<bool> showNewPasswordDialog(BuildContext context, AuthService auth) =>
    showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _NewPasswordDialog(auth: auth),
    ).then((saved) => saved ?? false);

class _NewPasswordDialog extends StatefulWidget {
  const _NewPasswordDialog({required this.auth});

  final AuthService auth;

  @override
  State<_NewPasswordDialog> createState() => _NewPasswordDialogState();
}

class _NewPasswordDialogState extends State<_NewPasswordDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_password.text.length < WelcomeScreen.minPasswordLength) {
      setState(() => _error = 'הסיסמה צריכה להיות באורך 8 תווים לפחות.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.updatePassword(_password.text);
      if (mounted) Navigator.pop(context, true);
    } on AuthFailure catch (failure) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = failure.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('בחירת סיסמה חדשה'),
      content: TextField(
        key: const Key('newPasswordField'),
        controller: _password,
        enabled: !_busy,
        obscureText: true,
        autofocus: true,
        textDirection: TextDirection.ltr,
        decoration: InputDecoration(
          labelText: 'סיסמה חדשה',
          helperText: 'לפחות 8 תווים',
          errorText: _error,
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('אחר כך'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('שמירה'),
        ),
      ],
    );
  }
}
