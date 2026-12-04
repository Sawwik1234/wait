# CaseArena API — build & run
FROM node:20-alpine AS build
WORKDIR /app

# install workspace deps (api subset)
COPY package.json ./
COPY apps/api/package.json apps/api/
RUN npm install --no-audit --no-fund --workspace api --include-workspace-root

# build
COPY tsconfig.base.json ./
COPY apps/api apps/api
ARG DATABASE_PROVIDER=sqlite
WORKDIR /app/apps/api
RUN case "$DATABASE_PROVIDER" in sqlite|postgresql) ;; *) exit 1 ;; esac \
    && sed -i "/^datasource db {/,/^}/s/provider = \"sqlite\"/provider = \"$DATABASE_PROVIDER\"/" prisma/schema.prisma \
    && npm run build

# --- runtime ---
FROM node:20-alpine
WORKDIR /app/apps/api
ENV NODE_ENV=production

COPY --from=build /app/node_modules /app/node_modules
COPY --from=build /app/apps/api /app/apps/api
COPY --from=build /app/package.json /app/package.json

# The generated client and schema both use the provider selected at build time.
CMD ["sh", "-c", "npx prisma db push --skip-generate && exec node dist/main.js"]
