import 'package:flutter/material.dart';
import 'core/constants/app_theme.dart';
import 'core/network/api_client.dart';
import 'core/storage/secure_storage_service.dart';
import 'core/widgets/shimmer_skeleton.dart';
import 'features/auth/auth_service.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/models/user_model.dart';
import 'features/dashboard/main_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppTheme.configureSystemUI();
  runApp(const RekaDanaMobileApp());
}

class RekaDanaMobileApp extends StatelessWidget {
  const RekaDanaMobileApp({super.key});

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    ApiClient.onSessionExpired = () {
      navigatorKey.currentState?.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(
            sessionExpiredMessage: 'Sesi Anda telah berakhir. Silakan masuk kembali.',
          ),
        ),
        (route) => false,
      );
    };

    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'RekaDana',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGateScreen(),
    );
  }
}

class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  final AuthService _authService = AuthService();
  late Future<UserModel?> _initAuthFuture;

  @override
  void initState() {
    super.initState();
    _initAuthFuture = _bootstrap();
  }

  Future<UserModel?> _bootstrap() async {
    await SecureStorageService().purgeLegacyServerOverride();
    return _authService.verifySession();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserModel?>(
      future: _initAuthFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const AuthGateSkeleton();
        }

        final user = snapshot.data;
        if (user != null) {
          return const MainShellScreen();
        }

        return const LoginScreen();
      },
    );
  }
}
