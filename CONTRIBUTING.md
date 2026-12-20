# 贡献指南（Contributing）

感谢你愿意为《静待佳机》（Cyan Bide Your Time；仓库 `UT-CBYT-Team/undertale-cyan-bide-your-time`）做出贡献。

## 提交贡献前

- 请先阅读 [AGENTS.md](AGENTS.md) 与 [二次创作与素材使用说明](FAN_CONTENT_POLICY.md)。
- 提交信息遵循 Conventional Commits，并参考 `.gitmessage.txt` 模板。
- 完成修改后运行仓库检查：

```bash
pnpm install --frozen-lockfile --ignore-scripts
pnpm run check
```

## 许可与授权约定

向本项目提交贡献即表示你同意以下约定；提交美术、音频、文字与文档等原创资产即视为同意受[《二次创作与素材使用说明》](FAN_CONTENT_POLICY.md)约束：

1. **代码贡献**（`*.gd` 脚本、场景与工程配置、校验工具与工作流等）：你同意以 [AGPL-3.0](LICENSE) 许可授权你的贡献。
2. **美术、音频、文字与文档资产贡献**（包括写在 `*.gd`、`*.tscn`、`*.tres` 中的原创剧情文本、对话与设定）：你同意：
   - 以 [CC BY-NC 4.0](LICENSE-ASSETS) 许可向本项目及下游使用者授权该贡献；
   - 该贡献同时受 [二次创作与素材使用说明](FAN_CONTENT_POLICY.md) 约束；
   - 你保证该贡献为你本人原创或已获得合法授权，不包含未经授权的第三方或《Undertale》原作素材，并已在 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) 中如实注明来源与许可。
3. 本项目为非官方《Undertale》同人作品，不接受任何以商业授权或商业发行为目标的贡献安排。
