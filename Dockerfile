FROM node:20-alpine

WORKDIR /app

COPY package.json package-lock.json* ./
RUN npm ci || npm install --only=production

COPY src ./src
COPY openapi.yaml ./openapi.yaml

ENV PORT=3000
EXPOSE 3000

CMD ["node", "src/server.js"]


