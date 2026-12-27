# syntax=docker/dockerfile:1
FROM ubuntu:24.04 AS flutter
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils libglu1-mesa fontconfig \
    && rm -rf /var/lib/apt/lists/*
# Official Flutter 3.50.1 stable / Dart 3.14.0 archive, Linux x64.
RUN curl --fail --location --retry 3 \
      https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.50.1-stable.tar.xz \
      --output /tmp/flutter.tar.xz \
    && echo '4ad17fc8462fbcef2ba19ff4a78c0a16b7147fde1add8578e267ea62cdb92678  /tmp/flutter.tar.xz' | sha256sum --check - \
    && tar -xf /tmp/flutter.tar.xz -C /opt \
    && rm /tmp/flutter.tar.xz \
    && git config --global --add safe.directory /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
RUN flutter config --no-analytics --enable-web && flutter precache --web
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get --enforce-lockfile

FROM flutter AS build
COPY . .
# Local JSON configurations are excluded from the build context. The app's
# declared assets still need these files; production uses defines below.
RUN cp config/development.example.json config/development.json \
    && cp config/production.example.json config/production.json
ARG APP_ENV=production
ARG DEMO_MODE=false
ARG PUBLIC_APP_URL
ARG FIREBASE_API_KEY
ARG FIREBASE_APP_ID
ARG FIREBASE_PROJECT_ID
ARG FIREBASE_MESSAGING_SENDER_ID
ARG FIREBASE_AUTH_DOMAIN
ARG FIREBASE_STORAGE_BUCKET
RUN if [ "$APP_ENV" = "production" ]; then \
      test "$DEMO_MODE" = "false" \
      && case "$PUBLIC_APP_URL" in https://?*) ;; *) echo 'PUBLIC_APP_URL must use HTTPS' >&2; exit 1;; esac; \
    else \
      case "$PUBLIC_APP_URL" in http://?*|https://?*) ;; *) echo 'PUBLIC_APP_URL must use HTTP or HTTPS' >&2; exit 1;; esac; \
    fi \
    && case "$PUBLIC_APP_URL" in */) echo 'PUBLIC_APP_URL must not end with /' >&2; exit 1;; esac \
    && if [ "$DEMO_MODE" != "true" ]; then \
      test -n "$FIREBASE_API_KEY" && test -n "$FIREBASE_APP_ID" \
      && test -n "$FIREBASE_PROJECT_ID" && test -n "$FIREBASE_MESSAGING_SENDER_ID"; \
    fi \
    && flutter build web --release --no-pub \
      --dart-define="APP_ENV=${APP_ENV}" \
      --dart-define="DEMO_MODE=${DEMO_MODE}" \
      --dart-define="API_BASE_URL=${PUBLIC_APP_URL}/api/v1" \
      --dart-define="FIREBASE_API_KEY=${FIREBASE_API_KEY}" \
      --dart-define="FIREBASE_APP_ID=${FIREBASE_APP_ID}" \
      --dart-define="FIREBASE_PROJECT_ID=${FIREBASE_PROJECT_ID}" \
      --dart-define="FIREBASE_MESSAGING_SENDER_ID=${FIREBASE_MESSAGING_SENDER_ID}" \
      --dart-define="FIREBASE_AUTH_DOMAIN=${FIREBASE_AUTH_DOMAIN}" \
      --dart-define="FIREBASE_STORAGE_BUCKET=${FIREBASE_STORAGE_BUCKET}"

FROM nginx:1.28-alpine AS runtime
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /app/build/web /usr/share/nginx/html
EXPOSE 80
