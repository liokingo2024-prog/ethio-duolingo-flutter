import 'package:flutter/material.dart';

import 'sound_effects.dart';

/// A small speaker button that mutes every effect in the app.
class SoundToggle extends StatelessWidget {
  const SoundToggle({super.key, this.color});

  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: soundEffects.enabled,
      builder: (BuildContext context, bool on, Widget? child) {
        return IconButton(
          tooltip: on ? 'Mute sounds' : 'Turn sounds on',
          onPressed: () {
            soundEffects.enabled.value = !on;
            if (!on) soundEffects.play(GameSound.tap);
          },
          iconSize: 20,
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 36, height: 36),
          icon: Icon(
            on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            color: color,
          ),
        );
      },
    );
  }
}
