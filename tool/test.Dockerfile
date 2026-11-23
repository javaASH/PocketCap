# Linux image for running `flutter test` when Windows Smart App Control blocks flutter_tester.exe.
# Build: docker build -t pocketcap-test:3.47.9 -f tool/test.Dockerfile tool
# Keep FLUTTER_VERSION equal to the version on the dev machine (`flutter --version`).
FROM debian:bookworm-slim

ARG FLUTTER_VERSION=3.47.9
RUN apt-get update \
 && apt-get install -y --no-install-recommends git curl unzip xz-utils ca-certificates libsqlite3-dev libglu1-mesa \
 && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"
RUN git config --global --add safe.directory /opt/flutter \
 && flutter config --no-analytics \
 && flutter precache --no-android --no-ios --no-web --no-windows --no-macos --linux \
 && flutter --version

# Tests run on a copy of the project, so the Windows .dart_tool folder is never touched.
WORKDIR /work
