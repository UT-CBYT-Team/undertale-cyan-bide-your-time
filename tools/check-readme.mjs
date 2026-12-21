import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';

const ROOT = path.resolve(import.meta.dirname, '..');
const ROOT_REAL = fs.realpathSync(ROOT);
const manifest = JSON.parse(
  fs.readFileSync(path.join(ROOT, '.github/repo-standard.json'), 'utf8'),
);

const TOKEN_PREFIX_REGEX = /\b(?:gh[pousr]_[A-Za-z0-9]{10,}|github_pat_[A-Za-z0-9_]{10,}|sk-[A-Za-z0-9]{10,}|AIza[0-9A-Za-z_-]{10,})/u;
const LOCAL_PATH_REGEX = /\/(?:home|Users)\/[A-Za-z0-9._-]+/u;

// 主语言对应 README.md，其余语言对应 README.<语言>.md。
const SECONDARY_README_FILES = {
  'zh-CN': 'README.zh-CN.md',
  'en': 'README.en.md',
};

const primary = manifest.readme.primary;
const languages = manifest.readme.languages;
const checkedFiles = languages.map((lang) => {
  const file = lang === primary ? 'README.md' : SECONDARY_README_FILES[lang];
  assert.ok(file, `不支持的语言标识：${lang}`);
  return { lang, file, rel: file };
});

let checkedLinks = 0;

function extractLinkTargets(text) {
  const targets = [];
  for (const match of text.matchAll(/!?\[[^\]]*\]\(([^)]+)\)/g)) {
    targets.push(match[1].trim());
  }
  for (const match of text.matchAll(/\b(?:src|href)="([^"]+)"/g)) {
    targets.push(match[1].trim());
  }
  return targets;
}

function resolveLocalTarget(fromDir, rawTarget) {
  let target = rawTarget.trim();
  if (target.startsWith('<') && target.endsWith('>')) {
    target = target.slice(1, -1);
  }
  target = target.split(/\s+/)[0].split('#')[0].split('?')[0];
  if (!target) return null;
  if (/^(?:https?:|mailto:|tel:|data:)/i.test(target)) return null;
  if (target.startsWith('#')) return null;

  let decoded;
  try {
    decoded = decodeURIComponent(target);
  } catch {
    return { error: '非法 URL 编码' };
  }
  const candidatePath = decoded.startsWith('/')
    ? path.resolve(ROOT, decoded.slice(1))
    : path.resolve(fromDir, decoded);
  const relative = path.relative(ROOT, candidatePath);
  if (relative === '..' || relative.startsWith(`..${path.sep}`) || path.isAbsolute(relative)) {
    return { error: '链接指向仓库外' };
  }
  return { path: candidatePath };
}

for (const item of checkedFiles) {
  const full = path.join(ROOT, item.file);
  assert.ok(fs.existsSync(full), `${item.rel}: 缺少 ${item.lang} README 文件`);
  const text = fs.readFileSync(full, 'utf8');

  if (manifest.category !== 'profile') {
    assert.ok(/^(?:#\s+\S+|<h1\b[^>]*>\s*\S+)/im.test(text), `${item.rel}: 缺少一级标题`);
  }
  assert.equal(LOCAL_PATH_REGEX.test(text), false, `${item.rel}: 触发内容卫生拦截 (local home path)`);
  assert.equal(TOKEN_PREFIX_REGEX.test(text), false, `${item.rel}: 触发内容卫生拦截 (token prefix)`);

  for (const other of checkedFiles) {
    if (other.file === item.file) continue;
    const escaped = other.file.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    const switchLink = new RegExp(`\\]\\((?:\\.\\/)?${escaped}\\)|href="(?:\\.\\/)?${escaped}"`);
    assert.ok(
      switchLink.test(text),
      `${item.rel}: 缺少指向 ${other.file} 的语言切换链接`,
    );
  }

  if (manifest.docsSite?.url) {
    const normalizedUrl = manifest.docsSite.url.replace(/\/$/, '');
    assert.ok(
      text.includes(normalizedUrl),
      `${item.rel}: 未包含文档站地址 ${manifest.docsSite.url}`,
    );
  }

  const fromDir = path.dirname(full);
  for (const rawTarget of extractLinkTargets(text)) {
    const resolved = resolveLocalTarget(fromDir, rawTarget);
    if (!resolved) continue;
    assert.equal(resolved.error, undefined, `${item.rel}: ${resolved.error} (${rawTarget})`);
    let realPath = null;
    let stat = null;
    try {
      realPath = fs.realpathSync(resolved.path);
      stat = fs.statSync(realPath);
    } catch {
      realPath = null;
      stat = null;
    }
    assert.ok(realPath && stat && stat.isFile(), `${item.rel}: 断链 (${rawTarget})`);
    const realRelative = path.relative(ROOT_REAL, realPath);
    assert.ok(
      realRelative !== '' &&
        realRelative !== '..' &&
        !realRelative.startsWith(`..${path.sep}`) &&
        !path.isAbsolute(realRelative),
      `${item.rel}: 链接指向仓库外 (${rawTarget})`,
    );
    checkedLinks += 1;
  }
}

console.log(
  `[check:readme] OK: ${checkedFiles.length} README files (${languages.join(', ')}), ${checkedLinks} relative links, 0 hygiene issues.`,
);
