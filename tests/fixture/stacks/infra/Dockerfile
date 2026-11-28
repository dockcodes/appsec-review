FROM node:20.11-alpine AS build
ARG NPM_TOKEN
ARG NODE_VERSION=20
ENV APP_ENV=production
ENV API_SECRET=please-do-not-ship-me
ENV DB_PASSWORD_FILE=/run/secrets/db_password
WORKDIR /app
COPY package.json package-lock.json ./
COPY .env.production .env
COPY .env.example .env.example
COPY config/certs/server.key /etc/ssl/private/server.key
ADD https://github.com/example/tool/releases/download/v1.2.3/tool.tar.gz /tmp/tool.tar.gz
ADD --checksum=sha256:24454f830cdb571e2c4ad15481119c43b3cafd48dd869a9b2945d1036d1dc68d https://example.com/tool-1.2.3.tar.gz /tmp/
RUN --mount=type=secret,id=npm_token npm ci
FROM node:20.11-alpine
USER node
HEALTHCHECK CMD wget -qO- http://localhost:3000/health || exit 1
