# Stage 1: Build the Flutter Web App
FROM ghcr.io/cirruslabs/flutter:3.19.0 AS build

WORKDIR /app
COPY . .

# Resolve dependencies
RUN flutter pub get
# Build for web
RUN flutter build web --release

# Stage 2: Serve with a lightweight Node.js server
FROM node:18-alpine

# Install 'serve' package
RUN npm install -g serve

# Copy built assets from builder stage
COPY --from=build /app/build/web /app/build

WORKDIR /app/build

# Render provides PORT env variable, serve uses it automatically or we specify
# serve listen on port 3000 by default, let's bind to 0.0.0.0
CMD ["sh", "-c", "serve -s . -l tcp://0.0.0.0:${PORT:-10000}"]
