# Ethio Amharic

An English-language learning app for Amharic. The first vertical slice is a
Duolingo-inspired Foundations lesson with five bite-sized multiple-choice
exercises covering greetings and everyday words.

The product direction is Ethiopian-first: Amharic is the learning language and
English is the interface language. The app uses original branding and content
structure rather than copying Duolingo artwork or proprietary assets.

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

## Current lesson flow

1. Open the English home screen.
2. Start **Foundations → Greetings & essentials**.
3. Answer five Amharic vocabulary questions.
4. Receive immediate answer feedback and a score.
5. Return to the path with the daily goal marked complete.

The home screen also includes four focused practice skills:

- **Spelling** — choose the correctly spelled Amharic word.
- **Word building** — arrange Amharic word tiles in order.
- **Pronouncing** — practice aloud with pronunciation guidance and self-marking.
- **Writing** — type the Amharic answer and receive exact-match feedback.

Each skill uses responsive lesson cards, animated selection states, progress
feedback, XP feedback, and a clear next-step action. Word building supports
tap-to-place tiles, remove-to-correct, shuffle, clear, and dragging from the
tile handle into the answer tray.

Every skill is now structured as three levels:

1. **Teach** — learn the target word, pronunciation, and tip.
2. **Test** — complete the focused exercise.
3. **Pass** — celebrate the result and unlock the next level.

Passing all levels ends with an animated achievement screen. A failed level
uses a review-and-retry flow instead of silently advancing.

Pronunciation is currently self-guided; microphone scoring is intentionally left
for a later iteration.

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
make test       # widget tests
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

The container serves the release web bundle on port `8080`.
