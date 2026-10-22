#!/usr/bin/env python3
"""Generates the app's short sound effects as 16-bit mono WAV files.

The effects are synthesised from sine partials with exponential decays, so the
repository needs no downloaded audio and the files stay small (about 250 kB in
total). Run `python3 tool/make_sfx.py` after changing a recipe.
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / 'assets' / 'sfx'


def note(
    freq: float,
    seconds: float,
    amp: float = 0.5,
    decay: float = 4.0,
    attack: float = 0.006,
    harmonics: tuple[tuple[float, float], ...] = ((1, 1.0), (2, 0.3), (3, 0.12)),
    glide: float | None = None,
) -> list[float]:
    """A single enveloped tone, optionally gliding to another pitch."""
    length = int(RATE * seconds)
    samples: list[float] = []
    phase = 0.0
    for index in range(length):
        progress = index / max(length - 1, 1)
        pitch = freq if glide is None else freq * (glide / freq) ** progress
        phase += 2 * math.pi * pitch / RATE
        tone = sum(
            partial * math.sin(phase * harmonic)
            for harmonic, partial in harmonics
        )
        rise = min(1.0, (index / RATE) / attack) if attack else 1.0
        samples.append(tone * amp * rise * math.exp(-decay * index / RATE))
    return samples


def shift(track: list[float], seconds: float) -> list[float]:
    return [0.0] * int(RATE * seconds) + track


def mix(*tracks: list[float]) -> list[float]:
    length = max(len(track) for track in tracks)
    out = [0.0] * length
    for track in tracks:
        for index, value in enumerate(track):
            out[index] += value
    return out


def write(name: str, track: list[float], peak: float = 0.72) -> None:
    top = max(abs(value) for value in track) or 1.0
    scaled = [value * peak / top for value in track]
    path = OUT / name
    with wave.open(str(path), 'wb') as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(RATE)
        handle.writeframes(
            b''.join(
                struct.pack('<h', int(max(-1.0, min(1.0, value)) * 32767))
                for value in scaled
            )
        )
    print(f'{name}: {len(scaled) / RATE:.2f}s, {path.stat().st_size / 1024:.0f} kB')


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)

    # A soft click for buttons and tiles.
    write(
        'tap.wav',
        note(1350, 0.045, amp=0.55, decay=90, harmonics=((1, 1.0), (2, 0.2))),
        peak=0.5,
    )

    # Two rising notes for a right answer.
    write(
        'correct.wav',
        mix(
            note(1046.5, 0.22, amp=0.5, decay=16),
            shift(note(1318.5, 0.34, amp=0.5, decay=12), 0.085),
            shift(note(2093.0, 0.30, amp=0.12, decay=18), 0.16),
        ),
    )

    # A soft low fall for a wrong answer: noticeable, never harsh.
    write(
        'wrong.wav',
        mix(
            note(
                233.1,
                0.18,
                amp=0.5,
                decay=10,
                harmonics=((1, 1.0), (2, 0.35), (3, 0.1)),
            ),
            shift(note(174.6, 0.30, amp=0.5, decay=8), 0.14),
        ),
        peak=0.6,
    )

    # Level complete: a C major arpeggio resolving into a held chord.
    write(
        'complete.wav',
        mix(
            shift(note(523.25, 0.45, amp=0.42, decay=7), 0.00),
            shift(note(659.25, 0.45, amp=0.42, decay=7), 0.10),
            shift(note(783.99, 0.45, amp=0.42, decay=7), 0.20),
            shift(note(1046.50, 0.55, amp=0.45, decay=6), 0.30),
            shift(
                mix(
                    note(523.25, 1.05, amp=0.28, decay=2.6),
                    note(659.25, 1.05, amp=0.24, decay=2.6),
                    note(783.99, 1.05, amp=0.22, decay=2.6),
                    note(1046.50, 1.05, amp=0.30, decay=2.2),
                ),
                0.52,
            ),
            shift(note(1568.0, 0.80, amp=0.10, decay=3.0), 0.55),
            shift(note(2093.0, 0.80, amp=0.08, decay=3.2), 0.62),
        ),
    )

    # The climber landing on the next stair.
    write(
        'step.wav',
        mix(
            note(110, 0.09, amp=0.6, decay=34, harmonics=((1, 1.0), (2, 0.2))),
            note(220, 0.05, amp=0.15, decay=50),
        ),
        peak=0.5,
    )

    # Microphone session blips.
    write(
        'listen-start.wav',
        note(640, 0.13, amp=0.4, decay=10, glide=1020),
        peak=0.45,
    )
    write(
        'listen-stop.wav',
        note(1020, 0.13, amp=0.35, decay=10, glide=640),
        peak=0.4,
    )


if __name__ == '__main__':
    main()
