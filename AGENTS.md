# AGENTS.md —— 《静待佳机》（Cyan Bide Your Time）协作约定

本仓库是 UT-CBYT-Team 的《Undertale》同人游戏《静待佳机》（英文名 Cyan Bide Your Time）的主代码仓库，遵循通用仓库规范（Schema-as-Source），规则以 `.github/repo-standard.json` 与本文件为准。

## 项目约定

1. **技术栈**：Godot 4.8 标准版（非 .NET）+ GDScript；不引入 C#、GDExtension 或原生库依赖，除非经维护者确认。
2. **目录边界**：
   - `AutoLoad/`：全局单例；跨场景共享状态放在 `GameData` 等 Autoload 中。
   - `Scenes/`、`Scripts/`：场景与脚本；新增遭遇战可参考 `Docs/BAMBOO_Encounter_Guide.md`。
   - `Assets/`：字体、音效与精灵；新增资源需注明来源与许可。
   - `Docs/`：开发文档（通过 `.gdignore` 避免 Godot 导入）。
   - 临时导出文件（如 `*.tmp`）不得提交。
3. **语言**：文档、注释与提交信息统一中文；代码标识符保持英文。

## 提交与协作规范

1. **提交标题**：遵循 Conventional Commits（`type(scope): 描述`，如 `feat(battle): ...`、`fix(item): ...`、`docs(guide): ...`），标题不超过 100 字符。
2. **提交正文**：参考 `.gitmessage.txt` 模板，说明原因与影响、实际验证结果与文档同步情况。
3. **作者与签名**：作者使用本人 GitHub 身份并推荐 SSH 签名；协作提交保留原作者署名，不重写他人历史。
4. **Co-Authored-By 尾注（可选）**：仅作本地提示，维护守卫与 CI 均**不强制检查**。若确有 AI 协作参与，可按需追加 `Co-Authored-By: 通用供应商名 <noreply@example.com>`；纯手写代码无需添加，不得虚构未参与者。
5. **推送边界**：未经明确授权不得执行 `push` 或改写远端历史。

## 质量门禁

修改仓库元数据、README、工作流或工具后运行：

```bash
pnpm install --frozen-lockfile --ignore-scripts
pnpm run check
```

修改 GDScript 或场景后，用 Godot 4.8 打开项目，或执行无头导入验证：

```bash
godot --headless --editor --quit --path .
```

## 维护守卫（本地）

仓库内置 `tools/repo_maintenance_guard.py` 与 `tools/repo_maintenance_hooks/`（需要 Python 3.10+），执行以下命令启用：

```bash
git config core.hooksPath tools/repo_maintenance_hooks
git config commit.template .gitmessage.txt
```

守卫在 `pre-commit` 扫描暂存内容中的疑似凭证与敏感路径、在 `commit-msg` 校验 Conventional Commits 标题、在 `pre-push` 复核待推送提交；**不校验 Co-Authored-By 尾注**。确属公开测试夹具的误报（仅限 `conformance/`、`tests/fixtures/`、`test/fixtures/` 路径），可在 `.repo-security-allowlist.json` 中按精确 sha256 登记例外并写明 `reason`。

## GitHub Actions 规范

- 每个 job 必须显式声明 `name`：主谓或动宾短语（或最多两个此类短语以「和/及/与/并」连接），禁止顿号、逗号、分号、斜杠、竖线、`&`、`·` 或表达式。
- 步骤型 job 的 `timeout-minutes` 不得小于 15 分钟（本仓库基线为 20 分钟），不得靠压缩超时兜底。
- 外部 `uses` 固定到 40 位 commit SHA；顶层 `permissions.contents: read`；配置 `concurrency`；`actions/checkout` 设置 `persist-credentials: false`。

## 信息卫生

- 禁止提交真实姓名、学校/单位、精确位置、个人邮箱、手机号、私有服务器 IP、私有仓库名称或内容、密钥/令牌及本机绝对路径。
- README 使用中英双语并保持同步（`README.md` 为主语言，`README.en.md` 为英文版）。
- 中文文档中的代码引用使用仓库相对路径，不写入本机绝对路径。

## 许可边界

- **代码**（GDScript 脚本、场景与工程配置、校验工具与工作流）：AGPL-3.0，见 `LICENSE`。
- **美术、音频、文字与文档资产**（`Assets/`、`Docs/` 等）：CC BY-NC 4.0，见 `LICENSE-ASSETS`。
- **二次创作与素材使用**：见 `FAN_CONTENT_POLICY.md`，说明允许的署名、平台收益与禁止的商业行为；贡献授权约定见 `CONTRIBUTING.md`。
- 新增文件时遵循对应许可；新增第三方素材须在 `THIRD_PARTY_NOTICES.md` 与 README 中注明来源与许可。
