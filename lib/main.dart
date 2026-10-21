import 'package:flutter/material.dart';

import 'home_page.dart';
import 'speech_service.dart';

const _appGreen = Color(0xFF16834B);
const _appBackground = Color(0xFFF6F8F4);

void main() {
  runApp(const FlutterApp());
}

class FlutterApp extends StatelessWidget {
  const FlutterApp({super.key, this.speech});

  /// Injected in tests; the platform implementation is used when null.
  final SpeechService? speech;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ethio Amharic',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _appGreen),
        scaffoldBackgroundColor: _appBackground,
        useMaterial3: true,
      ),
      home: HomePage(speech: speech),
    );
  }
}
