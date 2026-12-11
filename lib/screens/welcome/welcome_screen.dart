import 'package:material_ui/material_ui.dart';

import '../../services/auth_service.dart';
import '../../state/app_scope.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/responsive_body.dart';

enum _Mode { signIn, signUp }

/// S1 – welcome, sign-in and sign-up (feature 6: FR-1).
/// After a successful sign-in the app moves to home by itself.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  static const int minPasswordLength = 8;

  /// F6-2: a light check; the server has the final word.
  static bool isValidEmail(String email) =>
      RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  _Mode _mode = _Mode.signIn;
  bool _busy = false;
  bool _showPassword = false;
  String? _error;

  /// Shown after sign-up, until the user signs in (AC-1).
  String? _confirmSentTo;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  AuthService get _auth => AppScope.sessionOf(context).auth;

  void _setMode(_Mode mode) => setState(() {
    _mode = mode;
    _error = null;
    _confirm.clear();
  });

  Future<void> _submit() async {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final email = _email.text.trim();
    try {
      if (_mode == _Mode.signIn) {
        await _auth.signIn(email: email, password: _password.text);
        // The session moves the app to home (F6-5).
      } else {
        final outcome = await _auth.signUp(
          email: email,
          password: _password.text,
        );
        if (outcome == SignUpOutcome.confirmEmail && mounted) {
          setState(() {
            _confirmSentTo = email;
            _mode = _Mode.signIn;
            _password.clear();
            _confirm.clear();
          });
        }
      }
    } on AuthFailure catch (failure) {
      if (mounted) setState(() => _error = failure.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final sentTo = await showDialog<String>(
      context: context,
      builder: (context) =>
          _ResetPasswordDialog(auth: _auth, initialEmail: _email.text.trim()),
    );
    if (sentTo == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'אם $sentTo רשום, שלחנו אליו קישור לבחירת סיסמה חדשה.',
          textDirection: TextDirection.rtl,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final signUp = _mode == _Mode.signUp;
    return Scaffold(
      body: ResponsiveBody(
        bottom: PrimaryButton(
          key: const Key('authSubmit'),
          label: signUp ? 'הרשמה' : 'התחברות',
          icon: signUp ? Icons.person_add_alt_1 : Icons.login,
          onPressed: _busy ? null : _submit,
        ),
        children: [
          const SizedBox(height: 24),
          Icon(
            Icons.record_voice_over_rounded,
            size: 72,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'ראיון בכיס',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'מתאמנים על ראיון עבודה שמותאם בדיוק למשרה, '
            'ומקבלים משוב אחרי כל תשובה.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          SegmentedButton<_Mode>(
            segments: const [
              ButtonSegment(value: _Mode.signIn, label: Text('התחברות')),
              ButtonSegment(value: _Mode.signUp, label: Text('הרשמה')),
            ],
            selected: {_mode},
            showSelectedIcon: false,
            onSelectionChanged: _busy ? null : (s) => _setMode(s.first),
          ),
          const SizedBox(height: 16),
          if (_confirmSentTo != null) ...[
            Card(
              key: const Key('confirmEmailCard'),
              color: theme.colorScheme.primaryContainer,
              child: ListTile(
                leading: const Icon(Icons.mark_email_read_outlined),
                title: const Text('שלחנו לך מייל אימות'),
                subtitle: Text(
                  'לחצו על הקישור שנשלח אל $_confirmSentTo, '
                  'ואז התחברו כאן.',
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                children: [
                  TextFormField(
                    key: const Key('emailField'),
                    controller: _email,
                    enabled: !_busy,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'אימייל',
                      prefixIcon: Icon(Icons.alternate_email),
                    ),
                    validator: (value) =>
                        WelcomeScreen.isValidEmail(value ?? '')
                        ? null
                        : 'הזינו כתובת אימייל תקינה.',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('passwordField'),
                    controller: _password,
                    enabled: !_busy,
                    obscureText: !_showPassword,
                    textDirection: TextDirection.ltr,
                    autofillHints: [
                      signUp
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    decoration: InputDecoration(
                      labelText: 'סיסמה',
                      prefixIcon: const Icon(Icons.lock_outline),
                      helperText: signUp ? 'לפחות 8 תווים' : null,
                      suffixIcon: IconButton(
                        tooltip: _showPassword ? 'הסתר סיסמה' : 'הצג סיסמה',
                        onPressed: () =>
                            setState(() => _showPassword = !_showPassword),
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if ((value ?? '').isEmpty) return 'הזינו סיסמה.';
                      if (signUp &&
                          value!.length < WelcomeScreen.minPasswordLength) {
                        return 'הסיסמה צריכה להיות באורך 8 תווים לפחות.';
                      }
                      return null;
                    },
                    onFieldSubmitted: signUp ? null : (_) => _submit(),
                  ),
                  if (signUp) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('confirmPasswordField'),
                      controller: _confirm,
                      enabled: !_busy,
                      obscureText: !_showPassword,
                      textDirection: TextDirection.ltr,
                      decoration: const InputDecoration(
                        labelText: 'אימות סיסמה',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (value) =>
                          value == _password.text ? null : 'הסיסמאות לא זהות.',
                      onFieldSubmitted: (_) => _submit(),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              key: const Key('authError'),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          if (!signUp)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: _busy ? null : _forgotPassword,
                child: const Text('שכחתי סיסמה'),
              ),
            ),
          if (_busy) ...[
            const SizedBox(height: 12),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }
}

/// "שכחתי סיסמה": asks for the email and sends the reset link (F6-4).
/// Pops with the email it was sent to.
class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.auth, required this.initialEmail});

  final AuthService auth;
  final String initialEmail;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!WelcomeScreen.isValidEmail(email)) {
      setState(() => _error = 'הזינו כתובת אימייל תקינה.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.auth.sendPasswordReset(email);
      if (mounted) Navigator.pop(context, email);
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
      title: const Text('איפוס סיסמה'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('נשלח אליכם קישור לבחירת סיסמה חדשה.'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('resetEmailField'),
            controller: _email,
            enabled: !_busy,
            keyboardType: TextInputType.emailAddress,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(labelText: 'אימייל', errorText: _error),
            onSubmitted: (_) => _send(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('ביטול'),
        ),
        FilledButton(
          onPressed: _busy ? null : _send,
          child: const Text('שלחו קישור'),
        ),
      ],
    );
  }
}
