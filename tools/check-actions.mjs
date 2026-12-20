import fs from 'node:fs';
import path from 'node:path';
import assert from 'node:assert/strict';
import { parse } from 'yaml';

const ROOT = path.resolve(import.meta.dirname, '..');
const manifest = JSON.parse(
  fs.readFileSync(path.join(ROOT, '.github/repo-standard.json'), 'utf8'),
);

const PINNED_ACTION_RE = /^[A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+(?:\/[^@\s]+)?@[0-9a-f]{40}$/;
const JOB_NAME_FORBIDDEN_RE = /[、，,;；/|&·$\n\r]/u;
const JOB_NAME_CONNECTOR_RE = /\s*(?:和|及|与|并)\s*/u;
const JOB_NAME_VERB_RE = /(?:校验|检查|验证|核对|运行|执行|构建|编译|打包|发布|部署|上传|下载|安装|同步|更新|刷新|生成|测试|分析|审查|扫描|归档|清理|推送|拉取|确定|解析|准备|还原|复核|签发|续签|合并|读取|等候|协调|验收|修复|整理|补全|登记)/u;
const MIN_TIMEOUT_MINUTES = 15;

function assertJobName(name, context) {
  assert.equal(typeof name, 'string', `${context}: 缺少 job name`);
  const trimmed = name.trim();
  assert.ok(trimmed.length > 0, `${context}: job name 不能为空`);
  assert.equal(
    JOB_NAME_FORBIDDEN_RE.test(trimmed),
    false,
    `${context}: job name 禁止使用顿号、逗号、分号、斜杠、竖线、&、· 或表达式（${trimmed}）`,
  );
  const parts = trimmed.split(JOB_NAME_CONNECTOR_RE).map((part) => part.trim()).filter(Boolean);
  assert.ok(
    parts.length >= 1 && parts.length <= 2,
    `${context}: job name 最多由两个短语组成并用和/及/与/并连接（${trimmed}）`,
  );
  for (const part of parts) {
    assert.ok(part.length >= 2, `${context}: job name 短语过短（${part}）`);
    assert.match(
      part,
      JOB_NAME_VERB_RE,
      `${context}: job name 必须是主谓或动宾短语（${trimmed}）`,
    );
  }
}

function walkUses(node, callback) {
  if (Array.isArray(node)) {
    for (const item of node) walkUses(item, callback);
  } else if (node && typeof node === 'object') {
    for (const [key, value] of Object.entries(node)) {
      if (key === 'uses' && typeof value === 'string') callback(value);
      walkUses(value, callback);
    }
  }
}

let checkedWorkflows = 0;
let checkedUses = 0;
const checkedLocalActions = new Set();

// 解析 ./ 本地 action 路径并返回其元数据文件；路径必须位于仓库内且存在 action.yml/action.yaml。
function resolveLocalActionMeta(uses, context) {
  const relativePath = uses.slice(2).replace(/\/+$/, '') || '.';
  const rootReal = fs.realpathSync(ROOT);
  const absolute = path.resolve(ROOT, relativePath);
  assert.ok(
    absolute === ROOT || absolute.startsWith(ROOT + path.sep),
    `${context}: 本地 action 路径越界（${uses}）`,
  );
  assert.ok(fs.existsSync(absolute), `${context}: 本地 action 不存在（${uses}）`);
  const real = fs.realpathSync(absolute);
  assert.ok(
    real === rootReal || real.startsWith(rootReal + path.sep),
    `${context}: 本地 action 路径越界（${uses}）`,
  );
  const stat = fs.statSync(real);
  if (stat.isDirectory()) {
    for (const candidate of ['action.yml', 'action.yaml']) {
      const metaPath = path.join(real, candidate);
      if (fs.existsSync(metaPath) && fs.statSync(metaPath).isFile()) return metaPath;
    }
    assert.fail(`${context}: 本地 action 目录缺少 action.yml/action.yaml（${uses}）`);
  }
  assert.ok(
    stat.isFile() && /\.ya?ml$/.test(real),
    `${context}: 本地 action 必须指向目录或 action.yml/action.yaml（${uses}）`,
  );
  return real;
}

// 校验步骤中的 actions/checkout 必须禁用凭据持久化；用于工作流 job 步骤与本地复合 action 元数据。
function assertCheckoutCredentials(steps, context) {
  for (const step of steps ?? []) {
    if (typeof step?.uses === 'string' && step.uses.startsWith('actions/checkout@')) {
      assert.equal(
        step.with?.['persist-credentials'],
        false,
        `${context}: actions/checkout 必须设置 persist-credentials: false`,
      );
    }
  }
}

// 校验单个 uses 引用；./ 本地 action 会递归解析其元数据中的 uses，防止复合 action 绕过固定 SHA 检查。
function checkUsesReference(uses, context) {
  if (uses.startsWith('./')) {
    const metaPath = resolveLocalActionMeta(uses, context);
    if (checkedLocalActions.has(metaPath)) return;
    checkedLocalActions.add(metaPath);
    const metaRel = path.relative(ROOT, metaPath).split(path.sep).join('/');
    const metaDoc = parse(fs.readFileSync(metaPath, 'utf8'));
    assert.ok(metaDoc && typeof metaDoc === 'object', `${metaRel}: action 元数据 YAML 解析失败`);
    assertCheckoutCredentials(metaDoc.runs?.steps, metaRel);
    walkUses(metaDoc, (nestedUses) => checkUsesReference(nestedUses, `${metaRel}（被 ${context} 引用）`));
    return;
  }
  if (uses.startsWith('docker://')) {
    assert.match(
      uses,
      /^docker:\/\/[^@\s]+@sha256:[0-9a-f]{64}$/,
      `${context}: docker action 必须固定到 sha256 digest（${uses}）`,
    );
    checkedUses += 1;
    return;
  }
  assert.match(uses, PINNED_ACTION_RE, `${context}: uses=${uses} 未固定到 40 位 commit SHA`);
  checkedUses += 1;
}

function checkWorkflow(relPath) {
  const full = path.join(ROOT, relPath);
  assert.ok(fs.existsSync(full), `${relPath}: 工作流文件不存在`);
  const doc = parse(fs.readFileSync(full, 'utf8'));
  assert.ok(doc && typeof doc === 'object', `${relPath}: 工作流 YAML 解析失败`);

  const onKey = 'on' in doc ? doc.on : doc[true];
  assert.ok(onKey !== undefined, `${relPath}: 缺少 on 触发器声明`);
  assert.ok(doc.permissions && typeof doc.permissions === 'object' && !Array.isArray(doc.permissions), `${relPath}: 缺少顶层 permissions 对象`);
  assert.notEqual(doc.permissions['write-all'], true, `${relPath}: 禁止 write-all 权限`);
  assert.equal(doc.permissions.contents, 'read', `${relPath}: 顶层 permissions.contents 必须为 read`);
  for (const [scope, level] of Object.entries(doc.permissions)) {
    assert.ok(['read', 'none'].includes(level), `${relPath}: 顶层 permissions 仅允许 read/none（${scope}=${level}）`);
  }
  assert.ok(doc.concurrency, `${relPath}: 缺少 concurrency 并发控制`);
  assert.ok(doc.jobs && typeof doc.jobs === 'object' && Object.keys(doc.jobs).length > 0, `${relPath}: 缺少 jobs`);

  for (const [jobId, job] of Object.entries(doc.jobs)) {
    assertJobName(job.name, `${relPath}: job ${jobId}`);
    if (job.uses) {
      assert.match(job.uses, PINNED_ACTION_RE, `${relPath}: job ${jobId} 的可复用工作流未固定到 40 位 SHA`);
    } else {
      assert.ok(job['runs-on'], `${relPath}: job ${jobId} 缺少 runs-on`);
      assert.ok(
        Number.isInteger(job['timeout-minutes']) && job['timeout-minutes'] >= MIN_TIMEOUT_MINUTES,
        `${relPath}: job ${jobId} 的 timeout-minutes 必须为不小于 ${MIN_TIMEOUT_MINUTES} 的整数，避免浮动误差导致超时失败`,
      );
    }
    if (job.permissions !== undefined) {
      assert.ok(
        job.permissions && typeof job.permissions === 'object' && !Array.isArray(job.permissions),
        `${relPath}: job ${jobId} 的 permissions 必须为对象`,
      );
      assert.notEqual(job.permissions['write-all'], true, `${relPath}: job ${jobId} 禁止 write-all 权限`);
      for (const [scope, level] of Object.entries(job.permissions)) {
        assert.ok(
          ['read', 'write', 'none'].includes(level),
          `${relPath}: job ${jobId} 非法权限级别 ${scope}=${level}`,
        );
        assert.equal(
          level === 'write' && scope !== 'contents',
          false,
          `${relPath}: job ${jobId} 的写权限只允许 contents（${scope}=${level}）`,
        );
      }
    }
    assertCheckoutCredentials(job.steps, `${relPath}: job ${jobId}`);
  }

  walkUses(doc, (uses) => checkUsesReference(uses, relPath));

  checkedWorkflows += 1;
}

// 枚举 .github/workflows 下的全部工作流，以及 manifest 声明的路径，避免新增工作流漏检。
const workflowFiles = new Set();
for (const relPath of [manifest.workflows.ci, manifest.workflows.docsPages].filter(Boolean)) {
  workflowFiles.add(relPath);
}
const repoWorkflowsDir = path.join(ROOT, '.github/workflows');
if (fs.existsSync(repoWorkflowsDir)) {
  for (const file of fs.readdirSync(repoWorkflowsDir).filter((f) => /\.ya?ml$/.test(f)).sort()) {
    workflowFiles.add(path.posix.join('.github/workflows', file));
  }
}
for (const relPath of [...workflowFiles].sort()) {
  checkWorkflow(relPath);
}

const templateWorkflowsDir = path.join(ROOT, 'templates/.github/workflows');
if (fs.existsSync(templateWorkflowsDir)) {
  for (const file of fs.readdirSync(templateWorkflowsDir).filter((f) => /\.ya?ml$/.test(f)).sort()) {
    checkWorkflow(path.posix.join('templates/.github/workflows', file));
  }
}

console.log(
  `[check:actions] OK: ${checkedWorkflows} workflows, ${checkedUses} pinned action references, ${checkedLocalActions.size} local action metadata files, job names, permissions/concurrency/timeouts verified.`,
);
