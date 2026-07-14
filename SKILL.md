---
name: migrate-claude-skills-to-codex
description: 将一个或多个 Claude Code Skills、技能合集或插件技能目录迁移为 Codex 原生 Skills，包括盘点、去重、工具与路径适配、UI 元数据生成、资源保留和结构验证。用于用户要求迁移、转换、移植或安装 Claude Skills 到 Codex，或处理 ~/.claude/skills、Claude 插件中的 SKILL.md 时。
---

# 迁移 Claude Skills 到 Codex

将 Claude 技能迁移为可发现、可执行、可验证的 Codex Skills。始终保持源目录只读。

## 工作流

1. 确认源目录和目标目录。未指定目标时使用 `$CODEX_HOME/skills`；若未设置 `CODEX_HOME`，使用 `~/.codex/skills`。
2. 完整读取 Codex 的 `$skill-creator` 及其 `references/openai_yaml.md`，以当前规范为准。
3. 运行 `scripts/inventory-claude-skills.ps1` 盘点所有 `SKILL.md`、名称、哈希、支持文件及 Claude 专属引用。
4. 区分单技能目录与技能合集：
   - 单技能：根目录直接包含 `SKILL.md`。
   - 技能合集或插件：递归发现各个包含 `SKILL.md` 的子目录；不要把合集根目录误当成一个技能。
5. 按 frontmatter `name` 去重。内容哈希相同的重复项只迁移一次；同名但内容不同的项停止覆盖，比较差异并选择规范来源或重命名。
6. 为每个目标技能运行 `skill-creator/scripts/init_skill.py`。不要直接复制一个未经初始化的目录作为最终结果。
7. 只迁移执行所需文件：`SKILL.md`、被引用的参考资料、脚本和资产。不要迁移仓库级 README、变更日志、测试夹具或插件清单，除非技能运行明确依赖它们。
8. 按 `references/compatibility-map.md` 做语义适配。不要只做盲目字符串替换；逐项检查工具能力、授权边界、路径、子代理和生命周期差异。
9. 生成或更新每个技能的 `agents/openai.yaml`，至少包含 `display_name`、25–64 字符的 `short_description` 和显式提及 `$skill-name` 的 `default_prompt`。
10. 执行验证：
    - 对每个技能运行 `skill-creator/scripts/quick_validate.py`。
    - 运行 `scripts/audit-codex-skills.ps1` 检查元数据、残留 Claude 调用和缺失的本地 Markdown 链接。
    - 实际运行新增脚本或至少执行对应语法检查。
11. 报告迁移数量、去重数量、重命名、特殊适配、验证结果和需重启/新建 Codex 任务的提示。

## 安全边界

- 不修改、删除或移动 Claude 源目录中的文件。
- 覆盖已存在的 Codex 技能前，先检查差异；未经用户明确授权，不覆盖用户维护的不同版本。
- 写入 `~/.codex/skills` 等工作区外目录时，遵循 Codex 审批机制。
- 不将 Claude Hook 配置机械改写为虚构的 Codex Hook。将其重构为 Codex 支持的审批、安全规则或 `AGENTS.md` 工作流；若没有等价机制，明确标为不兼容。
- 不为破坏性命令创建宽泛、持久的审批前缀。

## 迁移质量标准

- 每个目录名与 frontmatter `name` 一致，并只使用小写字母、数字和连字符。
- frontmatter 仅包含 `name` 与 `description`。
- 描述同时说明能力和触发场景。
- 所有技能均有 `agents/openai.yaml`。
- 所有相对引用可解析，跨技能引用指向实际存在的 `$skill-name`。
- 不残留不可用的 Claude 工具调用、`.claude/settings.json` 写入流程或命名代理类型。
- 源目录哈希在迁移前后保持不变。

## 失败处理

- 官方校验器缺少 `PyYAML` 时，优先使用已有 Python 环境；若必须下载依赖，先取得网络与安装授权，并安装到临时目录而非污染项目。
- Windows 默认编码导致 `UnicodeDecodeError` 时，为校验进程设置 `PYTHONUTF8=1`，不要转码源文件。
- 若目标目录不可写，申请最小范围权限；不要改写到一个 Codex 不会自动发现的目录并宣称安装完成。

