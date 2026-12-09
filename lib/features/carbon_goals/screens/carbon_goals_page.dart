import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../auth/login_page.dart';
import '../services/carbon_goals_api.dart';

class CarbonGoalsPage extends StatefulWidget {
  const CarbonGoalsPage({super.key});

  @override
  State<CarbonGoalsPage> createState() => _CarbonGoalsPageState();
}

class _CarbonGoalsPageState extends State<CarbonGoalsPage> {
  final _api = CarbonGoalsApi();
  Future<Map<String, dynamic>>? _summary;

  void _load(Map<String, String> headers) {
    setState(() => _summary = _api.fetchSummary(headers));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Carbon Goals')),
        body: Center(
          child: FilledButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const LoginPage()),
            ),
            child: const Text('Log in to view your goal'),
          ),
        ),
      );
    }

    _summary ??= _api.fetchSummary(auth.authHeaders);
    return Scaffold(
      appBar: AppBar(title: const Text('Carbon Goals')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _summary,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(snapshot.error.toString()),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => _load(auth.authHeaders),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final data = snapshot.requireData;
          final goal = data['goal'] as Map<String, dynamic>?;
          final emissions = double.parse(data['daily_emissions'].toString());
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today: ${emissions.toStringAsFixed(2)} kg CO₂e',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 16),
                if (goal == null)
                  const Text('You have not set a daily goal yet.')
                else
                  Text(
                    'Daily target: ${goal['target_emissions']} kg CO₂e',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
