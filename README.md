# Ethio Amharic

An English-interface app for learning Amharic. It is one fixed path of one
hundred levels, grouped into five tracks that unlock in order — the learner never
picks a lesson format, the path decides it. Finish the alphabet and tracing
opens; finish tracing and the word track opens, and so on.

## The five tracks

| Levels | Track | What the learner does |
| --- | --- | --- |
| 1–20 | Alphabet | One consonant family per level (two for the last five), its seven vowel orders, and recognise/pick-the-sound drills |
| 21–30 | Trace | Draws the glyph with a finger or mouse; the app measures how much of the letter's ink the stroke covers |
| 31–55 | Words | Greetings, family, food, numbers, colours and daily vocabulary; spell with letter tiles, build phrases, speak |
| 56–80 | Sentences | Build a whole sentence from shuffled word tiles, choose its meaning, say it |
| 81–100 | Speaking | Produce real phrases, with a live transcript and a lenient match |

Track definitions, letter families, sentences and question generation all live in
`lib/curriculum.dart`. The path UI is `lib/home_page.dart`; the lesson is
`lib/lesson_page.dart`; tracing is `lib/letter_trace.dart`.

## How a level works

1. **Learn** — a letter with all seven orders (tap any form to hear it), or the
   new word/sentence with its meaning, pronunciation guide and a short tip.
2. **Round** — 4 to 6 questions: recognise, pick the meaning, spell with letter
   tiles, build the sentence, trace the glyph, or say it aloud. Each track uses
   the formats that fit it.
3. **Summary** — XP, accuracy, and the next level unlocks. Finishing the last
   level of a track announces the next track.

A wrong answer is explained immediately and then asked again at the end of the
round, so a level only passes when the queue is empty. Five hearts per level;
running out sends the learner through a short review with refilled hearts.

### Tracing

The letter is drawn twice in the trace card: a light outline and a fill. A
`TextPainter`-rendered mask of the same glyph supplies a few thousand ink sample
points. Strokes are converted to a coarse grid; a point counts as covered when a
stroke passes within a cell of it. At 60% the check button unlocks. If the mask
cannot be built (a font that has not loaded yet), the exercise falls back to
counting stroke length, so the learner is never stuck.

### Letters, not transliteration

The app bundles Noto Sans Ethiopic (regular and bold) as its UI font, so every
glyph — in the cards, the questions and the trace mask — is the real script on
web and Android rather than a system fallback. Transliterations are plain ASCII
(`le, lu, li, la, lay, l, lo`) so they render in every environment.

## The staircase

The path is drawn as a staircase: six steps per flight, then a switchback, with a
stringer running underneath the platforms. Each step is a block with a lit tread
over a shaded front face, so the climber has a surface to stand on: his feet land
on the tread with a contact shadow under them. Completed steps turn gold with a
check, the active step is green and breathes, locked steps show their number.
A stick figure stands on the active step. While waiting he runs a twelve-second
exercise loop, all in place: waves, three jumping jacks, two squats with his arms
out, two star jumps, an arms-overhead stretch that sways side to side, then rests.
His contact shadow shrinks and fades as he leaves the tread. When a level is
cleared he crouches, walks up the arc to the next step, lands with a squash, and
the camera scrolls up behind him. No lesson picker, no skill menu: the app chooses
the next level.

## Voice

Audio is real Amharic, with the device voice as a fallback:

- **Speaking out.** Every course word, letter form, sentence and phrase ships
  with a recorded Amharic clip in `assets/audio/` (255 clips, about 1.9 MB),
  played through `just_audio` by the *Hear it* button on the learn card and on
  the speaking question. The audio works offline and does not depend on an
  installed voice. If a clip is ever missing, `flutter_tts` falls back to the
  device voice, then to the pronunciation guide.
- **Regenerating the clips.** `python3 tool/fetch_audio.py` reads the word bank
  through `tool/dump_words.dart`, records one file per word, and rewrites
  `lib/word_audio.dart`.
- **Hearing you.** The speaking question opens the microphone
  (`speech_to_text`: the Web Speech API in a browser, the platform recogniser on
  Android), shows the live transcript, and when the session ends compares what it
  heard with the word. The check is lenient: an exact or contained match against
  the Amharic spelling, or an edit distance close enough to the pronunciation
  guide. A near miss passes; a different word does not, and is re-queued like any
  other wrong answer.
- **Fallbacks.** If the browser has no microphone, no recogniser, or permission is
  refused, the question says so and offers *Skip speaking*. Browsers only grant
  the microphone on `https://` or `localhost`.
- **Motion.** Playback and listening are animated, not just labelled: the speaker
  button shows a live equaliser while a clip plays, the word bounces, the
  microphone grows a shadow and three expanding halo rings while it records, and
  a spectrum under it follows the microphone level reported by the recogniser.

On Android the manifest declares `RECORD_AUDIO` and `INTERNET`, and adds the
`TTS_SERVICE` and `RecognitionService` query intents so the plugins can see the
installed engines.

## Requirements

- Linux with `curl`, `tar`, and `xz` for the first-time SDK bootstrap.
- Flutter `3.47.5`, pinned in `.flutter-version`.
- Docker is optional for the containerized web build.

The repository uses a project-local Flutter SDK under `.tools/`; it does not
modify the system installation or global shell configuration.

## Setup

```sh
make bootstrap
make deps
```

`make bootstrap` downloads the pinned SDK only when it is not already present.
The generated `pubspec.lock` keeps Dart package resolution reproducible.

## Run

```sh
make run
```

For a browser build served locally:

```sh
make build-web
make serve        # http://localhost:8080
```

`make serve` sends `Cache-Control: no-store`, so a reload always shows the
current build instead of a cached `main.dart.js`.

## Test and checks

```sh
make test       # curriculum + widget tests
make analyze    # static analysis
make check      # format, analysis, and tests
```

## Deploy

Build the static web bundle with `make build-web`; deploy `build/web` to a
static hosting provider. For a reproducible local container:

```sh
make docker-build
make docker-run
```

Progress is saved on the device: the web build writes to `localStorage` through
`shared_preferences`, the Android build to `SharedPreferences`. Relaunching the
app or refreshing the page resumes at the next uncleared level with the XP total
intact. The saved keys are `completed_levels` and `total_xp`.
