import 'dart:async';

import 'package:adipix/providers/auth_provider.dart';
import 'package:adipix/providers/body_tracking_provider.dart';
import 'package:adipix/providers/photo_upload_provider.dart';
import 'package:adipix/providers/plan_provider.dart';
import 'package:adipix/providers/progress_provider.dart';
import 'package:adipix/routes/routes.dart';
import 'package:adipix/services/api_service.dart';
import 'package:adipix/theme/app_theme.dart';
import 'package:adipix/utils/global_error_handler.dart';
import 'package:adipix/views/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

Future<void> main() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // ✅ Cargar variables de entorno
      await dotenv.load(fileName: ".env");

      GlobalErrorHandler.initialize();
      await ApiService.initialize();

      runApp(
        MultiProvider(
          providers: [
            // 1. AuthService (base)
            ChangeNotifierProvider(
              create: (_) => AuthService(),
            ),

            // 2. PlanProvider (depende de AuthService)
            ChangeNotifierProxyProvider<AuthService, PlanProvider>(
              create: (context) => PlanProvider(
                authService: context.read<AuthService>(),
              ),
              update: (context, auth, previous) {
                final provider = previous ?? PlanProvider(authService: auth);
                // Si no hay usuario (logout), limpiamos
                if (auth.user == null) provider.clearPlan();
                return provider;
              },
            ),

            // 3. PhotoUploadProvider (depende de AuthService y PlanProvider)
            ChangeNotifierProxyProvider<AuthService, BodyTrackingProvider>(
              create: (context) => BodyTrackingProvider(
                authService: context.read<AuthService>(),
              ),
              update: (context, auth, previous) {
                final provider =
                    previous ?? BodyTrackingProvider(authService: auth);
                // Si no hay usuario, limpiamos
                if (auth.user == null)
                  provider.clearData(); // ✅ Método agregado
                return provider;
              },
            ),
            // 4. ProgressProvider
            ChangeNotifierProxyProvider<AuthService, ProgressProvider>(
              create: (context) => ProgressProvider(
                authService: context.read<AuthService>(),
              ),
              update: (context, auth, previous) {
                final provider =
                    previous ?? ProgressProvider(authService: auth);
                // Si no hay usuario, limpiamos
                if (auth.user == null)
                  provider.clearData(); // ✅ Método agregado
                return provider;
              },
            ),

// 3. PhotoUploadProvider (depende de 4 providers)
            ChangeNotifierProxyProvider4<AuthService, PlanProvider,
                ProgressProvider, BodyTrackingProvider, PhotoUploadProvider>(
              create: (context) => PhotoUploadProvider(
                authService: context.read<AuthService>(),
                planProvider: context.read<PlanProvider>(),
                progressProvider: context.read<ProgressProvider>(),
                bodyTrackingProvider: context.read<BodyTrackingProvider>(),
              ),
              update: (context, auth, plan, progress, bodyTracking, previous) {
                final provider = previous ??
                    PhotoUploadProvider(
                      authService: auth,
                      planProvider: plan,
                      progressProvider: progress,
                      bodyTrackingProvider: bodyTracking,
                    );

                // Si no hay usuario, limpiamos
                if (auth.user == null) provider.clearState(); // Ya existía
                return provider;
              },
            ),
          ],
          child: const MyApp(),
        ),
      );
    },
    (error, stack) {
      GlobalErrorHandler.handleZoneError(error, stack);
    },
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Adipix App',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
        Locale('es', 'ES'),
      ],
      theme: AppTheme.lightTheme,
      home: SplashScreen(),
      onGenerateRoute: generateRoute,
    );
  }
}
