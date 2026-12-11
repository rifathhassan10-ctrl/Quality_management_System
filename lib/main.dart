import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'core/network/connectivity_service.dart';
import 'core/storage/local_storage_service.dart';
import 'repositories/task_repository.dart';
import 'repositories/user_repository.dart';
import 'screens/login_screen.dart';
import 'screens/shell_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/qms_records_service.dart';
import 'services/task_service.dart';
import 'services/user_service.dart';
import 'state/auth_provider.dart';
import 'state/qms_records_provider.dart';
import 'state/task_provider.dart';
import 'state/theme_provider.dart';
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
  late final LocalStorageService _storageService;
  late final AuthService _authService;
  late final ConnectivityService _connectivityService;
  late final AuthProvider _authProvider;
  late final TaskProvider _taskProvider;
  late final UserProvider _userProvider;
  late final QmsRecordsProvider _qmsRecordsProvider;
  late final ThemeProvider _themeProvider;

  @override
  void initState() {
    super.initState();
    _apiClient = ApiClient();
    _storageService = LocalStorageService();
    _authService = AuthService(_apiClient);
    _connectivityService = ConnectivityService(
      healthCheck: _authService.checkHealth,
    )..initialize();

    _authProvider = AuthProvider(
      _apiClient,
      _authService,
      storage: _storageService,
    );

    final taskRepo = TaskRepository(
      taskService: TaskService(_apiClient),
      storage: _storageService,
      connectivity: _connectivityService,
    );
    final userRepo = UserRepository(
      userService: UserService(_apiClient),
      storage: _storageService,
      connectivity: _connectivityService,
    );

    _taskProvider = TaskProvider(taskRepo);
    _userProvider = UserProvider(userRepo);
    _qmsRecordsProvider = QmsRecordsProvider(
      QmsRecordsService(_apiClient),
      _connectivityService,
    );
    _themeProvider = ThemeProvider()..initialize();

    _authProvider.addListener(_syncPollingState);
    _authProvider.initialize();
  }

  void _syncPollingState() {
    final authed = _authProvider.isAuthenticated;
    _connectivityService.configurePolling(
      enabled: authed,
      onPollTick: () => _taskProvider.loadTasks(silent: true),
    );
    if (!authed) {
      _taskProvider.clearAll();
      _userProvider.clearAll();
      _qmsRecordsProvider.clearAll();
    }
  }

  @override
  void dispose() {
    _authProvider.removeListener(_syncPollingState);
    _connectivityService.dispose();
    _authProvider.dispose();
    _taskProvider.dispose();
    _userProvider.dispose();
    _qmsRecordsProvider.dispose();
    _themeProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: _connectivityService),
        Provider.value(value: _storageService),
        ChangeNotifierProvider.value(value: _authProvider),
        ChangeNotifierProvider.value(value: _taskProvider),
        ChangeNotifierProvider.value(value: _userProvider),
        ChangeNotifierProvider.value(value: _qmsRecordsProvider),
        ChangeNotifierProvider.value(value: _themeProvider),
      ],
      child: Selector<ThemeProvider, ThemeMode>(
        selector: (_, t) => t.themeMode,
        builder: (context, themeMode, _) => MaterialApp(
          title: 'ikin QMS',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme(),
          darkTheme: AppTheme.darkTheme(),
          themeMode: themeMode,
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
      ),
    );
  }
}
