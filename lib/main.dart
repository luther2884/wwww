import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:ecommerce_app/screens/auth_wrapper.dart';
import 'package:provider/provider.dart';
import 'package:ecommerce_app/providers/cart_provider.dart';
import 'package:google_fonts/google_fonts.dart';

const Color kPrimaryGoldenCheese = Color(0xFFF8C531);
const Color kPrimaryDark = Color(0xFFE6B020);
const Color kSecondaryPastelPink = Color(0xFFF8B6A0);
const Color kBackgroundCream = Color(0xFFFFF7E6);
const Color kTextCaramel = Color(0xFFA36B3F);
const Color kTextWarmGray = Color(0xFF5A4A42);
const Color kCardBackground = Color(0xFFFFF7E6);
const Color kBorderColor = Color(0xFFF8B6A0);

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  try {
    // Add timeout to prevent infinite waiting
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        throw Exception('Firebase initialization timed out. Please check your internet connection.');
      },
    );

    // setPersistence() is only supported on web, so we skip it on mobile
    // Firebase Auth automatically persists on Android/iOS

    final cartProvider = CartProvider();
    cartProvider.initializeAuthListener();

    runApp(
      ChangeNotifierProvider.value(
        value: cartProvider,
        child: const MyApp(),
      ),
    );
    
    // Remove splash screen after app is running
    // Use a small delay to ensure the app is fully rendered
    Future.delayed(const Duration(milliseconds: 500), () {
      FlutterNativeSplash.remove();
    });
  } catch (e) {
    // If Firebase fails, still remove splash and show error
    print('Firebase initialization error: $e');
    FlutterNativeSplash.remove();
    
    runApp(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Failed to initialize app',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Error: $e',
                    style: const TextStyle(fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Please check your internet connection\nand try again.',
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'eCommerce App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimaryGoldenCheese,
          brightness: Brightness.light,
          primary: kPrimaryGoldenCheese,
          onPrimary: Colors.white,
          secondary: kSecondaryPastelPink,
          onSecondary: kTextCaramel,
          tertiary: kPrimaryGoldenCheese,
          onTertiary: Colors.white,
          background: kBackgroundCream,
          surface: Colors.white,
          onSurface: kTextCaramel,
          onBackground: kTextCaramel,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: kBackgroundCream,
        textTheme: GoogleFonts.latoTextTheme(
          Theme.of(context).textTheme.apply(
            bodyColor: kTextWarmGray,
            displayColor: kTextCaramel, // Headers use Caramel Brown
          ),
        ).copyWith(
          headlineLarge: GoogleFonts.lato(
            color: kTextCaramel,
            fontWeight: FontWeight.bold,
          ),
          headlineMedium: GoogleFonts.lato(
            color: kTextCaramel,
            fontWeight: FontWeight.bold,
          ),
          headlineSmall: GoogleFonts.lato(
            color: kTextCaramel,
            fontWeight: FontWeight.w600,
          ),
          titleLarge: GoogleFonts.lato(
            color: kTextCaramel,
            fontWeight: FontWeight.w600,
          ),
          titleMedium: GoogleFonts.lato(
            color: kTextCaramel,
            fontWeight: FontWeight.w600,
          ),
          labelLarge: GoogleFonts.lato(
            color: kPrimaryGoldenCheese,
            fontWeight: FontWeight.w600,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kTextCaramel,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 6,
            shadowColor: kPrimaryGoldenCheese.withOpacity(0.5),
          ).copyWith(
            overlayColor: WidgetStateProperty.resolveWith<Color?>(
              (Set<WidgetState> states) {
                if (states.contains(WidgetState.hovered)) {
                  return kPrimaryDark.withOpacity(0.1);
                }
                if (states.contains(WidgetState.pressed)) {
                  return kPrimaryDark.withOpacity(0.2);
                }
                return null;
              },
            ),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: kPrimaryGoldenCheese,
          foregroundColor: Colors.white,
          elevation: 8,
          highlightElevation: 12,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: kBorderColor, width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: kBorderColor, width: 1.5),
          ),
          labelStyle: TextStyle(color: kTextCaramel.withOpacity(0.8), fontWeight: FontWeight.w500),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: kPrimaryGoldenCheese, width: 2.5),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 3,
          color: Colors.white,
          shadowColor: kPrimaryGoldenCheese.withOpacity(0.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: kBorderColor.withOpacity(0.5), width: 1),
          ),
          clipBehavior: Clip.antiAlias,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFFFFDEB9),
          foregroundColor: kTextCaramel, // Headers use Caramel Brown
          elevation: 3,
          shadowColor: kPrimaryGoldenCheese.withOpacity(0.2),
          centerTitle: true,
          iconTheme: const IconThemeData(color: kTextCaramel, size: 26), // Icons use Caramel Brown
          titleTextStyle: GoogleFonts.lato(
            color: kTextCaramel,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        dividerTheme: DividerThemeData(
          color: kBorderColor,
          thickness: 1.5,
          space: 1,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: kSecondaryPastelPink,
          selectedColor: kPrimaryGoldenCheese,
          labelStyle: const TextStyle(color: kTextCaramel, fontWeight: FontWeight.w600),
          secondaryLabelStyle: const TextStyle(color: Colors.white),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 2,
          shadowColor: kPrimaryGoldenCheese.withOpacity(0.3),
        ),
        iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
            foregroundColor: kTextCaramel,
            hoverColor: kTextCaramel.withOpacity(0.1),
            highlightColor: kTextCaramel.withOpacity(0.2),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: kSecondaryPastelPink,
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ).copyWith(
            overlayColor: WidgetStateProperty.resolveWith<Color?>(
              (Set<WidgetState> states) {
                if (states.contains(WidgetState.hovered)) {
                  return kSecondaryPastelPink.withOpacity(0.1);
                }
                if (states.contains(WidgetState.pressed)) {
                  return kSecondaryPastelPink.withOpacity(0.2);
                }
                return null;
              },
            ),
          ),
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}