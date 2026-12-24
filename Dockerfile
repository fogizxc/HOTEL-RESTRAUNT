# One image per app: docker build --build-arg APP=api -t hos-api .   (APP = api | worker | web)
# Pin the base image by digest in phase 01 slice 1.
FROM node:22-slim AS build
ARG APP
WORKDIR /repo
COPY package.json package-lock.json tsconfig.base.json ./
COPY apps ./apps
COPY packages ./packages
RUN npm ci --ignore-scripts && npm run build --workspace apps/${APP} --if-present

FROM node:22-slim AS runtime
ARG APP
ENV NODE_ENV=production
WORKDIR /app
RUN useradd --system --uid 10001 --no-create-home app
COPY --from=build --chown=app:app /repo/node_modules ./node_modules
COPY --from=build --chown=app:app /repo/apps/${APP}/dist ./dist
USER 10001
EXPOSE 8080
HEALTHCHECK --interval=15s --timeout=3s CMD node -e "fetch('http://127.0.0.1:8080/health/live').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node", "dist/main.js"]
