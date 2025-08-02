import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image_formatter/Interstitial_ad_service.dart';
import 'Notifications.dart';
import 'firebase_options.dart';
import 'splash.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:provider/provider.dart';
import 'theme_notifier.dart';

Future<void> backgroundmessage(RemoteMessage message) async{

}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(backgroundmessage);

  await MobileAds.instance.initialize();
  final List<String> testDeviceIds = ['7DD63D7DDB82D4E9DA7E6316C7A179AF'];
  final RequestConfiguration configuration = RequestConfiguration(
    testDeviceIds: testDeviceIds,
  );
  MobileAds.instance.updateRequestConfiguration(configuration);

  InterstitialAdService.initialize();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeNotifier(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);

    return MaterialApp(
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        brightness: Brightness.light,
        bottomAppBarTheme: const BottomAppBarTheme(
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Color(0xFF475569)),
        scaffoldBackgroundColor: const Color(0xFFF8FAFF),
        useMaterial3: true,
      ),

      darkTheme: ThemeData(
        brightness: Brightness.dark,
        bottomAppBarTheme: const BottomAppBarTheme(
          color: Color(0xFF1F1F1F),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        scaffoldBackgroundColor: const Color(0xFF121212),
        useMaterial3: true,
      ),

      themeMode: themeNotifier.themeMode, // <-- Corrected line
      home: SplashScreen(),
    );
  }
}


