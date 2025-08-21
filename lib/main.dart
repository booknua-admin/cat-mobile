import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'screens/onboarding_screen.dart';
import 'screens/cat_personalization_screen.dart';
import 'screens/search_screen.dart';
import 'screens/arc_search_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    print('Note: .env file not found. Using mock responses.');
  }
  
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const MeowMobileApp());
}

class MeowMobileApp extends StatelessWidget {
  const MeowMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meow Mobile',
      theme: ThemeData(
        primaryColor: const Color(0xFF8B3FDB),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B3FDB),
          brightness: Brightness.light,
        ),
        fontFamily: 'SF Pro Display',
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      routes: {
        '/': (context) => const OnboardingScreen(),
        '/personalization': (context) => const CatPersonalizationScreen(),
        '/search': (context) => const ArcSearchScreen(), // Arc Search style interface
        '/classic-search': (context) => const SearchScreen(), // Keep old one as option
      },
    );
  }
}