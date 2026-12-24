// Strict rules. Install in phase 01 slice 1: eslint, typescript-eslint, eslint-plugin-react, eslint-plugin-react-hooks, eslint-plugin-security (exact pins, >14 days old).
import tseslint from 'typescript-eslint';
import react from 'eslint-plugin-react';
import hooks from 'eslint-plugin-react-hooks';
import security from 'eslint-plugin-security';

export default tseslint.config(
  { ignores: ['**/dist/**', '**/coverage/**', 'frontend/**', 'handoff/**', 'docs/**', 'node_modules/**'] },
  ...tseslint.configs.strictTypeChecked,
  security.configs.recommended,
  {
    languageOptions: { parserOptions: { projectService: true, tsconfigRootDir: import.meta.dirname } },
    rules: {
      '@typescript-eslint/no-explicit-any': 'error',
      '@typescript-eslint/no-floating-promises': 'error',
      '@typescript-eslint/no-misused-promises': 'error',
      '@typescript-eslint/switch-exhaustiveness-check': 'error',
      eqeqeq: ['error', 'always'],
      'no-eval': 'error', 'no-implied-eval': 'error', 'no-new-func': 'error',
      'no-console': 'error', // use the structured logger (redaction)
      'no-restricted-syntax': [
        'error',
        // SQL must be parameterised: no template literals with expressions passed to query()
        { selector: 'CallExpression[callee.property.name=/^(query|unsafe)$/] > TemplateLiteral[expressions.length>0]', message: 'Use parameters ($1) — never interpolate into SQL.' },
        { selector: 'CallExpression[callee.property.name=/^(query|unsafe)$/] > BinaryExpression[operator="+"]', message: 'Use parameters ($1) — never concatenate SQL.' },
        // money is integer minor units
        { selector: 'CallExpression[callee.property.name="toFixed"]', message: 'No toFixed in logic; format money with lib/money only.' },
        { selector: 'CallExpression[callee.name="parseFloat"]', message: 'No parseFloat; parse money to integer minor units with lib/money.' },
        { selector: 'MemberExpression[object.name=/^(localStorage|sessionStorage)$/]', message: 'No tokens/tenant data in web storage (FRONTEND.md).' },
      ],
      'no-restricted-imports': ['error', { paths: [
        { name: 'pg', message: 'Database access only through packages/kernel/db (tenant-bound transaction).' },
        { name: 'axios', message: 'Use the generated API client (apps/web) or the typed gateway adapter.' },
      ] }],
    },
  },
  { files: ['packages/kernel/src/db/**'], rules: { 'no-restricted-imports': 'off' } },
  { files: ['apps/web/**/*.{ts,tsx}'], plugins: { react, 'react-hooks': hooks },
    rules: { 'react/no-danger': 'error', 'react-hooks/rules-of-hooks': 'error', 'react-hooks/exhaustive-deps': 'error' } },
  { files: ['**/*.test.ts', 'tests/**'], rules: { 'no-restricted-syntax': 'off', 'no-console': 'off' } },
);
