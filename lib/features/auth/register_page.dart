import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../api/auth_service.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/left_drawer.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _confirmation = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await context.read<AuthService>().register(
      _user.text.trim(),
      _pass.text,
      _confirmation.text,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  InputDecoration _decoration() => InputDecoration(
    filled: true,
    fillColor: AppColors.text,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    errorStyle: const TextStyle(color: AppColors.bg),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide.none,
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
    child: Text(
      text,
      style: const TextStyle(
        color: AppColors.bg,
        fontWeight: FontWeight.bold,
        fontSize: 13,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      drawer: const LeftDrawer(),
      appBar: AppBar(
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
        title: const Text(
          'Food Catalog',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Register',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Buat akun untuk menyimpan paket, riwayat, dan target emisimu.',
                  style: TextStyle(color: AppColors.text, fontSize: 12),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.box,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Username'),
                        TextFormField(
                          controller: _user,
                          style: const TextStyle(color: AppColors.ink),
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Username tidak boleh kosong!'
                              : null,
                        ),
                        _label('Password'),
                        TextFormField(
                          controller: _pass,
                          obscureText: true,
                          style: const TextStyle(color: AppColors.ink),
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(),
                          validator: (value) => value == null || value.isEmpty
                              ? 'Password tidak boleh kosong!'
                              : null,
                        ),
                        _label('Konfirmasi password'),
                        TextFormField(
                          controller: _confirmation,
                          obscureText: true,
                          style: const TextStyle(color: AppColors.ink),
                          decoration: _decoration(),
                          onFieldSubmitted: (_) => _submit(),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Konfirmasi password tidak boleh kosong!';
                            }
                            if (value != _pass.text) {
                              return 'Password tidak sama.';
                            }
                            return null;
                          },
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12, left: 8),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: Color(0xFF8B1A1A),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.bg,
                              foregroundColor: AppColors.text,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            onPressed: _loading ? null : _submit,
                            child: Text(
                              _loading ? 'Memproses...' : 'Buat akun',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
