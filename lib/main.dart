import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'screens/login_screen.dart';
import 'screens/shell_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/task_service.dart';
import 'services/user_service.dart';
import 'state/auth_provider.dart';
import 'state/task_provider.dart';
import 'state/user_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QualiflowApp());
}

class QualiflowApp extends StatefulWidget {
  const QualiflowApp({super.key});

  @override
  State<QualiflowApp> createState() => _QualiflowAppState();
}

class _QualiflowAppState extends State<QualiflowApp> {
  late final ApiClient _apiClient;
  late final AuthProvider _authProvider;
  late final TaskProvider _taskProvider;
  late final UserProvider _userProvider;

  @override
  void initState() {
    super.initState();
    _apiClient = ApiClient();
    _authProvider = AuthProvider(_apiClient, AuthService(_apiClient))
      ..initialize();
    _taskProvider = TaskProvider(TaskService(_apiClient));
    _userProvider = UserProvider(UserService(_apiClient));
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider.value(value: _taskProvider),
        ChangeNotifierProvider.value(value: _userProvider),
      ],
      child: MaterialApp(
        title: 'Qualiflow QMS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme(),
        home: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            if (auth.isInitializing) {
              return const Scaffold(
                backgroundColor: AppTheme.navyPrimary,
                body: Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              );
            }
            return auth.isAuthenticated
                ? const ShellScreen()
                : const LoginScreen();
          },
        ),
      ),
    );
  }
}
