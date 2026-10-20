# Flutter App

A clean, testable Flutter starter app. The initial flow is a Material 3 counter
screen: launch the app, tap **Increment**, and observe the counter update.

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
