import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import Ajv2020 from 'ajv/dist/2020.js';
import addFormats from 'ajv-formats';
import { evaluateRepoStandard } from './evaluators/repo-standard.mjs';

const ROOT = path.resolve(import.meta.dirname, '..');

const SUITES = [
  {
    name: 'repo-standard',
    schemaFile: path.join(ROOT, 'schemas/repo-standard.schema.json'),
    conformanceDir: path.join(ROOT, 'conformance/repo-standard'),
    schemaInvalidErrorCode: 'REPO_STANDARD_SCHEMA_INVALID',
    evaluate: (input) => evaluateRepoStandard(input),
  },
];

function readJsonFiles(dir) {
  if (!fs.existsSync(dir)) return [];
  return fs
    .readdirSync(dir)
    .filter((f) => f.endsWith('.json'))
    .sort()
    .map((f) => ({
      file: f,
      data: JSON.parse(fs.readFileSync(path.join(dir, f), 'utf8')),
    }));
}

const ajv = new Ajv2020({ allErrors: true, strict: false });
addFormats(ajv);

let totalValid = 0;
let totalInvalid = 0;

for (const suite of SUITES) {
  const schema = JSON.parse(fs.readFileSync(suite.schemaFile, 'utf8'));
  assert.ok(schema.$id, `${suite.name}: 缺少 $id`);
  assert.ok(schema.title, `${suite.name}: 缺少 title`);
  assert.ok(schema.description, `${suite.name}: 缺少 description`);
  assert.ok(
    Array.isArray(schema['x-invariants']) && schema['x-invariants'].length > 0,
    `${suite.name}: 缺少 x-invariants`,
  );
  assert.ok(
    Array.isArray(schema['x-error-codes']) && schema['x-error-codes'].length > 0,
    `${suite.name}: 缺少 x-error-codes`,
  );

  const validate = ajv.compile(schema);
  const validCases = readJsonFiles(path.join(suite.conformanceDir, 'valid'));
  const invalidCases = readJsonFiles(path.join(suite.conformanceDir, 'invalid'));

  assert.ok(validCases.length > 0, `${suite.name}: valid 黄金向量不能为空`);
  assert.ok(invalidCases.length > 0, `${suite.name}: invalid 黄金向量不能为空`);

  for (const { file, data } of validCases) {
    const schemaOk = validate(data.input);
    assert.equal(
      schemaOk,
      true,
      `${suite.name}/valid/${file} Schema 校验失败: ${JSON.stringify(validate.errors)}`,
    );
    const evalRes = suite.evaluate(data.input);
    assert.equal(
      evalRes.ok,
      true,
      `${suite.name}/valid/${file} 判定器失败: ${JSON.stringify(evalRes.errors)}`,
    );
    totalValid += 1;
  }

  const coveredErrorCodes = new Set();

  for (const { file, data } of invalidCases) {
    assert.ok(
      data.expectedErrorCode,
      `${suite.name}/invalid/${file} 缺少 expectedErrorCode`,
    );
    const schemaOk = validate(data.input);
    const evalRes = suite.evaluate(data.input);
    const emitted = new Set(evalRes.errors);
    if (!schemaOk) {
      emitted.add(suite.schemaInvalidErrorCode);
    }
    assert.equal(
      schemaOk && evalRes.ok,
      false,
      `${suite.name}/invalid/${file} 本应被拒绝却通过校验`,
    );
    assert.ok(
      emitted.has(data.expectedErrorCode),
      `${suite.name}/invalid/${file} 期望错误码 ${data.expectedErrorCode}，实际得到 ${JSON.stringify([...emitted])}`,
    );
    coveredErrorCodes.add(data.expectedErrorCode);
    totalInvalid += 1;
  }

  const declaredCodes = schema['x-error-codes'].map((item) => item.code);
  for (const code of declaredCodes) {
    assert.ok(
      coveredErrorCodes.has(code),
      `${suite.name}: 标准错误码 ${code} 尚未在 conformance/${path.basename(suite.conformanceDir)}/invalid/ 中提供对照黄金向量`,
    );
  }

  // 同时校验实际声明文件；若仓库自带 templates/ 模板（如标准模板仓），一并校验模板声明文件
  const exampleFiles = ['.github/repo-standard.json'];
  if (fs.existsSync(path.join(ROOT, 'templates/.github/repo-standard.json'))) {
    exampleFiles.push('templates/.github/repo-standard.json');
  }
  for (const rel of exampleFiles) {
    const full = path.join(ROOT, rel);
    assert.ok(fs.existsSync(full), `${rel}: 缺少仓库标准声明文件`);
    const data = JSON.parse(fs.readFileSync(full, 'utf8'));
    const schemaOk = validate(data);
    assert.equal(
      schemaOk,
      true,
      `${rel} Schema 校验失败: ${JSON.stringify(validate.errors)}`,
    );
    const evalRes = suite.evaluate(data);
    assert.equal(
      evalRes.ok,
      true,
      `${rel} 判定器失败: ${JSON.stringify(evalRes.errors)}`,
    );
  }
}

console.log(
  `[check:schemas] OK: ${SUITES.length} schemas compiled, ${totalValid} valid vectors passed, ${totalInvalid} invalid vectors rejected with exact expected error codes (100% error-code coverage).`,
);
