FROM node:22.11-alpine
WORKDIR /app
COPY . .
RUN npm ci && npm run build
CMD ["npx", "vite", "preview", "--host"]
