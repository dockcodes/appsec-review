FROM node:22.11-alpine
WORKDIR /app
COPY . .
RUN npm ci && npx ng build
CMD ["npx", "ng", "serve", "--host", "0.0.0.0"]
