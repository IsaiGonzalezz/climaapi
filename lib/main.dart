import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'weather_screen.dart';
import 'weather_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Web necesita path relativo a assets
  final envPath = kIsWeb ? 'assets/.env' : '.env';
  await dotenv.load(fileName: envPath);

  runApp(MyApp(service: WeatherService(apiKey: dotenv.env['OPENWEATHER_API_KEY']!)));
}

class MyApp extends StatelessWidget {
  final WeatherService service;
  const MyApp({super.key, required this.service});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Clima Lab 1',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: WeatherScreen(service: service),
    );
  }
}
