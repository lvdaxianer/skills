import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import test from 'node:test';

const skillRoot = join(dirname(fileURLToPath(import.meta.url)), '..', '..');

test('prodflow README covers full flow, environment responsibilities and RSI implementation', () => {
  const readme = readFileSync(join(skillRoot, 'prodflow', 'README.md'), 'utf8');
  const requiredTexts = [
    'Intake routing',
    'PRD',
    'Main Worker',
    'Product review Worker',
    'Engineering review Worker',
    'Development environment',
    'Testing and acceptance environment',
    'Deployment environment',
    'DEVELOPMENT_READY',
    'FINAL_AUDIT_PASSED',
    'service-deployment',
    'global',
    'project',
    'current',
    'File injection',
    'Prompt injection',
    'MCP injection',
    '.product/rsi/audit.jsonl',
    'CLAUDE.md',
    'AGENTS.md',
    'SQLite',
    'evidence'
  ];
  for (const requiredText of requiredTexts) {
    assert.equal(readme.includes(requiredText), true, `README missing: ${requiredText}`);
  }
});

test('prodflow README links and key commands point to current directories', () => {
  const readme = readFileSync(join(skillRoot, 'prodflow', 'README.md'), 'utf8');
  assert.equal(readme.includes('product-delivery-workflow/'), false);
  assert.equal(readme.includes('prodflow/references/control-plane'), true);
  assert.equal(readme.includes('npm test --prefix prodflow/references/control-plane'), true);
  assert.equal(readme.includes('npm run mcp --prefix prodflow/references/control-plane'), true);
});

test('prodflow bilingual READMEs cross-reference each other and Chinese version exists', () => {
  const en = readFileSync(join(skillRoot, 'prodflow', 'README.md'), 'utf8');
  const zh = readFileSync(join(skillRoot, 'prodflow', 'README.zh-CN.md'), 'utf8');
  assert.equal(en.includes('./README.zh-CN.md'), true);
  assert.equal(zh.includes('./README.md'), true);
  assert.equal(zh.includes('需求分流'), true);
});
