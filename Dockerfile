FROM node:20-alpine AS build
WORKDIR /app

COPY package*.json ./
RUN npm ci

COPY . .
RUN npm run build

FROM caddy:2-alpine

# Runtime configuration baked into the image, as a path inside the build context.
# Override to ship a site's own WebAPI address and sign-in providers, e.g.
#   docker build --build-arg CONFIG_LOCAL=.settings/prod/config-local.json .
ARG CONFIG_LOCAL=docker/config-local.json

# Defaults for the Caddyfile's site address and TLS directive; both can still be
# set when the container starts. Behind a load balancer that terminates TLS, use
# a plain-HTTP address and any non-TLS directive, e.g.
#   --build-arg CADDY_HOSTNAME=http://:8080 --build-arg CADDY_TLS_DIRECTIVE="encode gzip"
ARG CADDY_HOSTNAME=localhost
ARG CADDY_TLS_DIRECTIVE="tls internal"
ENV CADDY_HOSTNAME=${CADDY_HOSTNAME} \
    CADDY_TLS_DIRECTIVE=${CADDY_TLS_DIRECTIVE}

COPY --from=build /app/dist /srv/atlas
COPY ${CONFIG_LOCAL} /srv/atlas/config-local.json
COPY Caddyfile /etc/caddy/Caddyfile
EXPOSE 80 443
