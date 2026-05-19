import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/app_provider.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/admin_screen.dart';
import 'themes/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SmartCheckpointApp());
}

class SmartCheckpointApp extends StatelessWidget {
  const SmartCheckpointApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppProvider(),
      child: Consumer<AppProvider>(
        builder: (context, provider, _) => MaterialApp(
          title: 'Smart Checkpoint',
          debugShowCheckedModeBanner: false,
          themeMode: provider.themeMode,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          builder: (context, child) {
            return Stack(
              children: [
                if (child != null) child,
                Positioned(
                  bottom: 24,
                  right: 24,
                  child: SafeArea(
                    child: FloatingActionButton(
                      heroTag: 'theme_toggle_fab',
                      mini: true,
                      backgroundColor: AdminColors.surface(context),
                      foregroundColor: AdminColors.textPrimary(context),
                      elevation: 4,
                      onPressed: provider.toggleTheme,
                      child: Icon(
                        provider.themeMode == ThemeMode.dark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
          routes: {
            '/': (_) => const AuthGate(),
            '/login': (_) => const LoginScreen(),
            '/home': (_) => const HomeScreen(),
            '/admin': (_) => const AdminScreen(),
          },
          initialRoute: '/',
        ),
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();

    return StreamBuilder(
      stream: provider.authStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.hasData
            ? const HomeScreen()
            : const LoginScreen();
      },
    );
  }
}
