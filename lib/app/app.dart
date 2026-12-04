import 'package:finance_tracker/app/router.dart';
import 'package:finance_tracker/core/config/app_config.dart';
import 'package:finance_tracker/core/data/auth_repository.dart';
import 'package:finance_tracker/core/data/mock_auth_repository.dart';
import 'package:finance_tracker/core/data/finance_repository.dart';
import 'package:finance_tracker/core/data/mock_finance_repository.dart';
import 'package:finance_tracker/core/data/supabase/supabase_auth_repository.dart';
import 'package:finance_tracker/core/data/supabase/supabase_finance_repository.dart';
import 'package:finance_tracker/core/theme/app_theme.dart';
import 'package:finance_tracker/features/auth/cubit/auth_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  // The router needs the AuthCubit for its redirects, so both are created
  // once here and the cubit is provided to the tree below.
  late final AuthRepository _authRepo;
  late final AuthCubit _auth;
  late final GoRouter _router;

  /// The last field that had focus. The browser blurs the page when the user
  /// switches to another application, which drops Flutter's focus; this is
  /// put back when the app is resumed.
  FocusNode? _lastFocused;

  void _trackFocus() {
    final node = FocusManager.instance.primaryFocus;
    final isField =
        node != null &&
        node.context?.findAncestorWidgetOfExactType<EditableText>() != null;
    if (isField) _lastFocused = node;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // After the frame, so the browser's own focus events have settled.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final node = _lastFocused;
      final current = FocusManager.instance.primaryFocus;
      final somethingFocused =
          current != null && current != FocusManager.instance.rootScope;
      if (!mounted ||
          somethingFocused ||
          node == null ||
          node.context == null ||
          !node.canRequestFocus) {
        return;
      }
      node.requestFocus();
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FocusManager.instance.addListener(_trackFocus);
    _authRepo = AppConfig.useSupabase
        ? SupabaseAuthRepository(Supabase.instance.client)
        : MockAuthRepository();
    _auth = AuthCubit(_authRepo);
    _router = createRouter(_auth);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_trackFocus);
    WidgetsBinding.instance.removeObserver(this);
    _router.dispose();
    _auth.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<AuthRepository>.value(
      value: _authRepo,
      child: BlocProvider<AuthCubit>.value(
        value: _auth,
        child: RepositoryProvider<FinanceRepository>(
          create: (_) => AppConfig.useSupabase
              ? SupabaseFinanceRepository(Supabase.instance.client)
              : MockFinanceRepository(),
          child: MaterialApp.router(
            title: 'Money Tracker',
            theme: AppTheme.light(),
            routerConfig: _router,
            debugShowCheckedModeBanner: false,
          ),
        ),
      ),
    );
  }
}
