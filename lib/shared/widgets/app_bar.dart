import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../theme/app_text.dart';
import '../../features/custom_meals/widgets/fp_button.dart';
import '../../features/auth/login_page.dart';

import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';

void openLogin(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const LoginPage()),
  );
}

class FpAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool showMenu;

  const FpAppBar({super.key, this.showMenu = true});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return AppBar(
      backgroundColor: AppColors.box,
      foregroundColor: AppColors.bg,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: showMenu,
      titleSpacing: showMenu ? 0 : 16,
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            width: 32,
            height: 32,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          Text('FoodPrint', style: FpText.title(22)),
        ],
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: FpButton(
            auth.isLoggedIn ? 'Logout · ${auth.username ?? ''}' : 'Login',
            style: FpButtonStyle.secondary,
            compact: true,
            onPressed: () async {
              if (auth.isLoggedIn) {
                await context.read<AuthService>().logout();
              } else {
                openLogin(context);
              }
            },
          ),
        ),
      ],
    );
  }
}
