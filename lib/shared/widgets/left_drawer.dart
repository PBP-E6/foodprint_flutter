import 'package:material_ui/material_ui.dart';

import '../../main.dart';

class LeftDrawer extends StatelessWidget {
  const LeftDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(color: Color(0xFFEAF29D)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Image.asset(
                  'assets/images/foodprint_logo.png',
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
                SizedBox(height: 4),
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
        ],
      ),
    );
  }
}
