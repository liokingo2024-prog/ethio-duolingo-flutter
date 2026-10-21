# Ethio Amharic

An English-interface app for learning Amharic. One fixed path, one hundred
levels, from single greetings to full phrases — the learner never picks a lesson
format, the path decides it.

## How a level works

1. **Learn** — the new word, its English meaning, a pronunciation guide and a
   short tip, plus the words being reviewed.
2. **Round** — 5 to 8 questions that escalate with difficulty: recognise the
   word, pick its meaning, review earlier words, build a phrase, type it, say it
   aloud.
3. **Summary** — XP, accuracy, and the next level unlocks.

A wrong answer is explained immediately and then asked again at the end of the
round, so a level only passes when the queue is empty. Five hearts per level;
running out sends the learner through a short review with refilled hearts.

## Difficulty ladder

| Levels | Band | What the learner does |
| --- | --- | --- |
| 1–20 | Beginner | Tap-only questions, heavy explanation, one new word per level |
| 21–40 | Elementary | Adds review questions from earlier words |
| 41–60 | Intermediate | Phrase building with word tiles |
| 61–80 | Advanced | Typing the Amharic word |
| 81–100 | Expert | Longer rounds and phrase production, all formats mixed |

Level definition and question generation live in `lib/curriculum.dart`; the path
UI is `lib/home_page.dart`; the lesson is `lib/lesson_page.dart`.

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

The app uses the device voice rather than bundled recordings:

- **Speaking out.** `flutter_tts` reads the word from the *Hear it* button on the
  learn card and on the speaking question. When the device has an Amharic voice
  (`am-ET`) the Amharic script is spoken; otherwise the pronunciation guide is
  spoken with the English voice, so there is always something to hear.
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
python3 -m http.server 8080 --directory build/web
```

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

Progress is kept in memory for now: relaunching the app restarts the path at
level 1.
