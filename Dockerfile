# Build Stage
FROM dart:stable AS build

WORKDIR /app
COPY pubspec.yaml ./
RUN dart pub get

COPY . .
RUN dart pub get --offline
RUN dart compile exe bin/mockforge.dart -o bin/mockforge

# Execution Stage
FROM subfuzion/alpine-sqlite:latest AS runtime
COPY --from=build /app/bin/mockforge /bin/mockforge

EXPOSE 8080
ENTRYPOINT ["/bin/mockforge", "start", "--port", "8080", "--host", "0.0.0.0"]
