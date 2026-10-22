import 'package:flutter/material.dart';

import 'home_page.dart';
import 'sound_effects.dart';
import 'speech_service.dart';

const _appGreen = Color(0xFF16834B);
const _appBackground = Color(0xFFF6F8F4);

/// On a wide screen the app is kept at phone width, centred, with a soft
/// backdrop: a stretched phone interface on a desktop browser looks broken.
const double _maxAppWidth = 520;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Warm the effects so the first tap is instant; failures stay silent.
  soundEffects.preload();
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
        fontFamily: 'NotoSansEthiopic',
        useMaterial3: true,
      ),
      home: HomePage(speech: speech),
      builder: (BuildContext context, Widget? child) {
        if (child == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            if (constraints.maxWidth <= _maxAppWidth) return child;
            return DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0xFFEDF3E9), Color(0xFFD9E4D5)],
                ),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxAppWidth),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _appBackground,
                      border: Border.symmetric(
                        vertical: BorderSide(
                          color: Colors.black.withValues(alpha: 0.06),
                        ),
                      ),
                      boxShadow: <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 48,
                          spreadRadius: 2,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: ClipRect(child: child),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
