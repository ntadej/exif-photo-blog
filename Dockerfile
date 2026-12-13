# syntax=docker/dockerfile:1
FROM node:24-alpine AS build
WORKDIR /app
# the bundled corepack is too old to verify recent pnpm signatures
RUN npm install -g corepack@latest && corepack enable
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile
COPY . .
# force-static pages are prerendered from the database; the secret is not
# written to any layer
RUN --mount=type=secret,id=POSTGRES_URL,env=POSTGRES_URL pnpm build

FROM node:24-alpine
WORKDIR /app
ENV NODE_ENV=production PORT=3000 HOSTNAME=0.0.0.0
COPY --from=build --chown=node:node /app/public ./public
COPY --from=build --chown=node:node /app/.next/standalone ./
COPY --from=build --chown=node:node /app/.next/static ./.next/static
USER node
EXPOSE 3000
CMD ["node", "server.js"]
