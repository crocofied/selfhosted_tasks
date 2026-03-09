# Stage 1: Build Flutter web app
FROM ghcr.io/cirruslabs/flutter:3.27.4 AS build

ARG API_URL=http://localhost:3000

WORKDIR /app

# Copy dependency files first for better layer caching
COPY pubspec.yaml pubspec.lock* ./
RUN flutter pub get

# Copy the rest of the source
COPY . .

# Build web with the given API URL baked in at compile time
RUN flutter build web --dart-define=API_URL=${API_URL}

# Stage 2: Serve the built app with Nginx
FROM nginx:1.27-alpine

COPY --from=build /app/build/web /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
