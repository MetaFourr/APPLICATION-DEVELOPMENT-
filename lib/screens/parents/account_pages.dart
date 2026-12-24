import 'dart:convert';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../main.dart';
import '../theme/app_color.dart';
import '../theme/app_language.dart';

Widget _page(String title, List<Widget> children) => Scaffold(
      backgroundColor: AppColor.bgColor,
      appBar: AppBar(
        backgroundColor: AppColor.bgColor,
        foregroundColor: AppColor.textPrimary,
        title: Text(title),
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: children),
    );

Widget _card(Widget child) => Card(
      color: AppColor.cardColor,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColor.borderColor),
      ),
      child: child,
    );

Widget _tile(IconData icon, String title, String? subtitle, VoidCallback? onTap) => _card(ListTile(
      leading: Icon(icon, color: AppColor.primaryPink),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: onTap,
    ));

void _snack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  Future<void> _copyData(BuildContext context) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;
    try {
      final profile = await supabase.from('profiles').select().eq('id', user.id).maybeSingle();
      final babies = await supabase.from('babies').select().eq('user_id', user.id);
      await Clipboard.setData(ClipboardData(text: jsonEncode({'profile': profile, 'babies': babies})));
      if (context.mounted) _snack(context, 'Data copied.');
    } catch (e) {
      if (context.mounted) _snack(context, '$e');
    }
  }

  @override
  Widget build(BuildContext context) => _page('Privacy & data', [
        _tile(Icons.copy_rounded, 'Copy my data', 'Copies your profile and baby details', () => _copyData(context)),
        _tile(Icons.delete_outline_rounded, 'Delete account', 'Contact support to delete your account.', null),
      ]);
}

class SecurityPage extends StatefulWidget {
  const SecurityPage({super.key});

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _snack(context, success);
    } on AuthException catch (e) {
      if (mounted) _snack(context, e.message);
    } catch (e) {
      if (mounted) _snack(context, '$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _changePassword() {
    if (_password.text.length < 8 || _password.text != _confirm.text) {
      _snack(context, 'Use at least 8 characters and make both match.');
      return;
    }
    _run(() async {
      await supabase.auth.updateUser(UserAttributes(password: _password.text));
      _password.clear();
      _confirm.clear();
    }, 'Password updated.');
  }

  Widget _field(TextEditingController c, String label) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: c,
          obscureText: true,
          decoration: InputDecoration(labelText: context.tr(label), border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) => _page('Password & security', [
        _field(_password, 'New password'),
        _field(_confirm, 'Confirm password'),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColor.primaryPink),
          onPressed: _busy ? null : _changePassword,
          child: const Text('Change password'),
        ),
        const SizedBox(height: 24),
        _tile(Icons.devices_rounded, 'Sign out other devices', null, _busy
            ? null
            : () => _run(() => supabase.auth.signOut(scope: SignOutScope.others), 'Other devices signed out.')),
      ]);
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  Widget _faq(String question, String answer) => _card(ExpansionTile(
        title: Text(question),
        childrenPadding: const EdgeInsets.all(16),
        children: [Text(answer)],
      ));

  @override
  Widget build(BuildContext context) => _page('Help & support', [
        _faq('How do I add a baby?', 'Open Account and tap Add baby.'),
        _faq('How do I change the language?', 'Open Account and tap Language.'),
        // TODO: replace with your real support email
        _tile(Icons.mail_outline_rounded, 'Contact us', 'support@example.com', null),
        _tile(Icons.groups_rounded, 'Community rules', 'Be kind, protect privacy, and ask a doctor for medical advice.', null),
      ]);
}