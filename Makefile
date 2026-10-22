SHELL := /bin/sh

FLUTTER := $(CURDIR)/tool/flutter
DART := $(CURDIR)/tool/dart

.PHONY: bootstrap deps format analyze test check run build-web serve docker-build docker-run

bootstrap:
	@./tool/bootstrap_flutter.sh

deps:
	@$(FLUTTER) pub get

format:
	@$(DART) format --output=none --set-exit-if-changed lib test

analyze:
	@$(FLUTTER) analyze --no-pub

test:
	@$(FLUTTER) test --no-pub

check: format analyze test

run: deps
	@$(FLUTTER) run

build-web: deps
	@$(FLUTTER) build web --release --pwa-strategy=none
	@./tool/harden_web.sh

serve:
	@python3 tool/serve.py --port 8080 --directory build/web

docker-build:
	@docker build --tag flutter-app:local .

docker-run:
	@docker run --rm --publish 8080:8080 flutter-app:local
