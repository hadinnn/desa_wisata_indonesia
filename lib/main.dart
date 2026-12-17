import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/desa_wisata.dart';
import 'providers/auth_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/notes_provider.dart';
import 'providers/recent_provider.dart';
import 'providers/search_filter_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/detail_screen.dart';
import 'screens/main_screen.dart';
import 'screens/sign_in_screen.dart';
import 'screens/sign_up_screen.dart';
import 'utils/crypto_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CryptoHelper.seedDemoUsers();
  final auth = AuthProvider();
  await auth.restoreSession();
  final favorites = FavoriteProvider();
  final notes = NotesProvider();
  if (auth.currentUsername != null) {
    await favorites.load(auth.currentUsername!);
    await notes.load(auth.currentUsername!);
  }
  final theme = ThemeProvider();
  await theme.load();
  final recent = RecentProvider();
  await recent.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: favorites),
        ChangeNotifierProvider.value(value: notes),
        ChangeNotifierProvider(create: (_) => SearchFilterProvider()),
        ChangeNotifierProvider.value(value: theme),
        ChangeNotifierProvider.value(value: recent),
      ],
      child: const DesaWisataApp(),
    ),
  );
}

class DesaWisataApp extends StatelessWidget {
  const DesaWisataApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    const seedColor = Color(0xFF512DA8);
    return MaterialApp(
      title: 'Desa Wisata Indonesia',
      debugShowCheckedModeBanner: false,
      themeMode: theme.mode,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seedColor),
        useMaterial3: true,
        cardTheme: const CardThemeData(clipBehavior: Clip.antiAlias),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        cardTheme: const CardThemeData(clipBehavior: Clip.antiAlias),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const MainScreen(),
        '/signin': (_) => const SignInScreen(),
        '/signup': (_) => const SignUpScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/detail') {
          final desa = settings.arguments;
          if (desa is! DesaWisata) {
            throw ArgumentError('Rute detail membutuhkan data DesaWisata.');
          }
          return MaterialPageRoute<void>(
            builder: (_) => DetailScreen(desa: desa),
            settings: settings,
          );
        }
        return null;
      },
    );
  }
}
