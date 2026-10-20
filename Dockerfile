FROM debian:bookworm-slim

ARG FLUTTER_VERSION=3.47.5
ENV DEBIAN_FRONTEND=noninteractive
ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"

RUN apt-get update \
    && apt-get install --no-install-recommends --yes \
        ca-certificates \
        clang \
        cmake \
        curl \
        file \
        git \
        libglu1-mesa \
        libgtk-3-dev \
        liblzma-dev \
        libstdc++-12-dev \
        ninja-build \
        pkg-config \
        python3 \
        unzip \
        xz-utils \
        zip \
    && rm -rf /var/lib/apt/lists/* \
    && curl --fail --location --retry 3 \
        "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
        --output /tmp/flutter.tar.xz \
    && tar -xf /tmp/flutter.tar.xz --directory /opt \
    && rm /tmp/flutter.tar.xz \
    && flutter config --no-analytics

WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY . .
RUN flutter build web --release

EXPOSE 8080
CMD ["python3", "-m", "http.server", "8080", "--bind", "0.0.0.0", "--directory", "/app/build/web"]
