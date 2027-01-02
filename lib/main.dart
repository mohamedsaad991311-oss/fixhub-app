import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_env.dart';
import 'core/localization/locale_provider.dart';
import 'core/providers/prefs_provider.dart';
import 'core/router/app_router.dart';
import 'core/theme/theme_provider.dart';
import 'l10n/app_localizations.dart';
import 'features/auth/presentation/services/session_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  try {
    // 1. تهيئة Hive
    await Hive.initFlutter();

    // 2. تهيئة SharedPreferences
    final prefs = await SharedPreferences.getInstance();

    // 3. تهيئة التواريخ
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');

    // 4. تهيئة Supabase
    if (AppEnv.isSupabaseConfigured) {
      await Supabase.initialize(
        url: AppEnv.supabaseUrl,
        anonKey: AppEnv.supabaseAnonKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
          autoRefreshToken: true,
          detectSessionInUri: false,
        ),
      );
      debugPrint('✅ Supabase initialized');
      debugPrint('🔑 Supabase URL: ${AppEnv.supabaseUrl}');
      debugPrint(
          '🔑 Supabase isLoggedIn: ${Supabase.instance.client.auth.currentSession != null}');
      debugPrint(
          '🔑 Supabase currentUser: ${Supabase.instance.client.auth.currentUser?.id}');
    } else {
      debugPrint('⚠️ Supabase NOT configured — running offline');
    }

    // 5. تشغيل التطبيق
    runApp(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
        ],
        child: const SessionManagerWidget(
          child: TakkaApp(),
        ),
      ),
    );
  } catch (e, stack) {
    // في حالة حدوث أي خطأ عند التشغيل، يظهر على الشاشة بدلاً من إغلاق التطبيق
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Colors.white,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SelectableText(
                'CRASH ERROR:\n\n$e\n\n$stack',
                style: const TextStyle(color: Colors.red, fontSize: 13),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TakkaApp extends ConsumerWidget {
  const TakkaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider);
    final lightTheme = ref.watch(lightThemeProvider);
    final darkTheme = ref.watch(darkThemeProvider);
    final themeMode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'TAKKA',
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [
        Locale('ar'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: media.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.10,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}