// Architecture rules from docs/build/ARCHITECTURE.md. Run: npm run arch
module.exports = {
  forbidden: [
    { name: 'no-circular', severity: 'error', from: {}, to: { circular: true } },
    { name: 'modules-only-via-public-api', severity: 'error',
      comment: 'A module may import another module only through its index.ts (exported service interface).',
      from: { path: '^apps/api/src/modules/([^/]+)/' },
      to: { path: '^apps/api/src/modules/(?!$1/)[^/]+/', pathNot: '^apps/api/src/modules/[^/]+/index\\.ts$' } },
    { name: 'kernel-has-no-business-logic', severity: 'error', from: { path: '^packages/kernel/' }, to: { path: '^apps/' } },
    { name: 'web-never-imports-api-or-db', severity: 'error', from: { path: '^apps/web/' }, to: { path: '^(apps/api|apps/worker|packages/kernel/src/db)/' } },
    { name: 'no-dev-deps-in-prod', severity: 'error', from: { path: '^apps/(api|worker)/src', pathNot: '\\.test\\.ts$' }, to: { dependencyTypes: ['npm-dev'] } },
  ],
  options: { doNotFollow: { path: 'node_modules' }, tsPreCompilationDeps: true, tsConfig: { fileName: 'tsconfig.base.json' } },
};
