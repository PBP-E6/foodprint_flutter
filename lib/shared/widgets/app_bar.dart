
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../api/auth_service.dart';
import '../../features/auth/login_page.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

void openLogin(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => const LoginPage(),
    ),
  );
}

class _AuthAction extends StatelessWidget {
  const _AuthAction();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final loggedIn = auth.isLoggedIn;

    return Padding(
      padding: const EdgeInsets.only(right: 16),
      child: FilledButton(
        onPressed: () async {
          if (loggedIn) {
            await context.read<AuthService>().logout();
          } else {
            openLogin(context);
          }
        },
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.secondary,
          foregroundColor: AppColors.bg,
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 7,
          ),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          loggedIn ? 'Logout · ${auth.username ?? ''}' : 'Login',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class FpAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;

  const FpAppBar({
    super.key,
    required this.title,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      surfaceTintColor: Colors.transparent,
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      actions: const [_AuthAction()],
    );
  }
}

class HomeAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  const HomeAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      surfaceTintColor: Colors.transparent,
      titleSpacing: 0,
      title: Row(
        children: [
          Image.asset(
            'assets/images/logo.png',
            height: 36,
          ),
          const SizedBox(width: 8),
          Text(
            'FoodPrint',
            style: FpText.title(22),
          ),
        ],
      ),
      actions: const [_AuthAction()],
    );
  }
}
