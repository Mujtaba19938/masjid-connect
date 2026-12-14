import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config.dart';
import 'core/theme/app_theme.dart';
import 'routing/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    publishableKey: AppConfig.supabasePublishableKey,
  );
  final signedIn = Supabase.instance.client.auth.currentSession != null;
  // Allows opening a specific screen on web, e.g. /#/prayer for previews.
  final fragment = Uri.base.fragment;
  final start = fragment.startsWith('/')
      ? fragment
      : (signedIn ? '/home' : '/welcome');
  runApp(ProviderScope(child: MosqueApp(initialLocation: start)));
}

class MosqueApp extends StatefulWidget {
  const MosqueApp({super.key, this.initialLocation = '/welcome'});

  final String initialLocation;

  @override
  State<MosqueApp> createState() => _MosqueAppState();
}

class _MosqueAppState extends State<MosqueApp> {
  late final _router = buildRouter(initialLocation: widget.initialLocation);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: _router,
    );
  }
}
