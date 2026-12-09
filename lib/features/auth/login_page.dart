import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../api/auth_service.dart';
import '../../shared/theme/app_colors.dart';
import '../../shared/widgets/left_drawer.dart';
import 'register_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final err = await context.read<AuthService>().login(
      _user.text.trim(),
      _pass.text,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.pop(context);
    } else {
      setState(() {
        _error = err;
        _loading = false;
      });
    }
  }

  Future<void> _openRegister() async {
    final registered = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (_) => const RegisterPage()),
    );
    if (registered == true && mounted) Navigator.pop(context);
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
                  'Login',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Masuk untuk menyimpan paket, riwayat, dan target emisimu.',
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
                        // === Username ===
                        _label('Username'),
                        TextFormField(
                          controller: _user,
                          style: const TextStyle(color: AppColors.ink),
                          textInputAction: TextInputAction.next,
                          decoration: _decoration(),
                          validator: (String? value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Username tidak boleh kosong!';
                            }
                            return null;
                          },
                        ),

                        // === Password ===
                        _label('Password'),
                        TextFormField(
                          controller: _pass,
                          obscureText: true,
                          style: const TextStyle(color: AppColors.ink),
                          decoration: _decoration(),
                          onFieldSubmitted: (_) => _submit(),
                          validator: (String? value) {
                            if (value == null || value.isEmpty) {
                              return 'Password tidak boleh kosong!';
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

                        // === Tombol Masuk ===
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.bg,
                              foregroundColor: AppColors.text,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                            onPressed: _loading ? null : _submit,
                            child: Text(_loading ? 'Memproses...' : 'Masuk'),
                          ),
                        ),
                        Center(
                          child: TextButton(
                            onPressed: _loading ? null : _openRegister,
                            child: const Text('Belum punya akun? Daftar'),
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
