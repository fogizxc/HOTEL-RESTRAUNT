# apps/api
Fastify API. Layout: `src/main.ts`, `src/modules/<module>/{index.ts (public service interface),routes.ts,service.ts,repo.ts,events.ts}`, `src/pipeline/*` (ARCHITECTURE.md request pipeline). Modules import each other only via `index.ts` (enforced by `npm run arch`). All DB access through `packages/kernel` tenant-bound transactions. Created in phase 01 slice 1.
