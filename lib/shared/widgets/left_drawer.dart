import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../api/auth_service.dart';
import '../../features/auth/login_page.dart';
import '../../main.dart';

class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFFEAF29D)),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  width: 35,
                  height: 35,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: 4),
                const Text(
                  'FoodPrint',
                  style: TextStyle(
                    color: Color(0xFF31582B),
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tahu jejak karbon di setiap piringmu.',
                  style: TextStyle(color: Color(0xFF31582B)),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.home_outlined),
            title: const Text('Home'),
            onTap: () {
              Navigator.popUntil(context, (route) => route.isFirst);
            },
          ),
          for (final module in modules)
            ListTile(
              leading: Icon(module.icon),
              title: Text(module.name),
              onTap: () {
                // Tutup drawer dulu, lalu buka halaman modul.
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => module.page),
                );
              },
            ),
          const Divider(),
          if (auth.isLoggedIn)
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text('Halo, ${auth.username}'),
              subtitle: auth.isStaff ? const Text('Admin') : null,
            ),
          ListTile(
            leading: Icon(auth.isLoggedIn ? Icons.logout : Icons.login),
            title: Text(auth.isLoggedIn ? 'Logout' : 'Login'),
            onTap: () async {
              final navigator = Navigator.of(context);
              navigator.pop(); // tutup drawer
              if (auth.isLoggedIn) {
                await auth.logout();
              } else {
                navigator.push(
                  MaterialPageRoute<void>(builder: (_) => const LoginPage()),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}
