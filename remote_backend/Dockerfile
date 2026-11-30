# ==============================================================================
# STAGE 1: Compile Dart Native Executable
# ==============================================================================
FROM dart:3.7 AS build

WORKDIR /app

# Resolve dependencies first for optimal Docker layer caching
COPY pubspec.* ./
RUN dart pub get

# Copy source and compile AOT native binary
COPY . .
RUN dart compile exe bin/server.dart -o bin/tka_remote_backend

# ==============================================================================
# STAGE 2: Minimal Production Runtime Image
# ==============================================================================
FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create non-privileged system user
RUN useradd --system --uid 10001 --create-home tkauser

WORKDIR /app
COPY --from=build /app/bin/tka_remote_backend /app/tka_remote_backend

USER tkauser

ENV ENVIRONMENT=production
ENV HOST=0.0.0.0
ENV PORT=8787

EXPOSE 8787

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD curl -fsS http://127.0.0.1:8787/health || exit 1

ENTRYPOINT ["/app/tka_remote_backend"]

