# Digest fijado para que el build sea reproducible.
FROM node:20-alpine@sha256:fb4cd12c85ee03686f6af5362a0b0d56d50c58a04632e6c0fb8363f609372293 AS build

WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . ./
RUN npm run build

FROM nginxinc/nginx-unprivileged:1.27-alpine@sha256:65e3e85dbaed8ba248841d9d58a899b6197106c23cb0ff1a132b7bfe0547e4c0

ENV BACKEND_UPSTREAM=backend:8080 NGINX_RESOLVER=127.0.0.11
COPY nginx.conf /etc/nginx/templates/default.conf.template

# Carpeta generada por Angular; puede cambiarse con --build-arg.
ARG DIST_DIR=parking-frontend
COPY --from=build --chown=101:101 /app/dist/${DIST_DIR}/browser/ /usr/share/nginx/html/

EXPOSE 8080

# Verifica que Nginx pueda servir la aplicación.
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD wget -qO- http://127.0.0.1:8080/ | grep -q '<app-root>'

