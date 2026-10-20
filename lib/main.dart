import 'package:flutter/material.dart';

import 'polished_home_page.dart';

const _appGreen = Color(0xFF16834B);
const _appBackground = Color(0xFFF6F8F4);

void main() {
  runApp(const FlutterApp());
}

class FlutterApp extends StatelessWidget {
  const FlutterApp({super.key});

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
      home: const PolishedHomePage(),
    );
  }
}
