# Claude 到 Codex 兼容性映射

## 目录与发现

| Claude 约定 | Codex 迁移策略 |
| --- | --- |
| `~/.claude/skills/<name>` | 默认迁移到 `$CODEX_HOME/skills/<name>` 或 `~/.codex/skills/<name>` |
| 插件根目录中的 `skills/*` | 将每个含 `SKILL.md` 的子目录作为独立技能 |
| `.claude-plugin/`、`commands/`、`hooks/` | 不自动作为 Skill 复制；先判断是否有 Codex 等价能力 |
| `CLAUDE.md` | 项目指令通常映射为 `AGENTS.md`，但必须保留原有优先级 |

## 工具语义

| Claude 表述 | Codex 等价或迁移动作 |
| --- | --- |
| `Task` / `Agent` | `spawn_agent`；使用 `send_message`、`followup_task`、`wait_agent` 协调 |
| `TodoWrite` | `update_plan` |
| `Bash` | `shell_command` |
| `Read` / `Glob` / `Grep` | `shell_command`，文本搜索优先 `rg` |
| `Write` / `Edit` | `apply_patch` |
| `AskUserQuestion` | 直接询问，或在允许时使用用户输入工具 |
| `Skill` tool | Codex 的技能触发和完整读取流程；显式引用写作 `$skill-name` |
| Claude 命名代理类型 | 使用通用 `spawn_agent`，把代理提示词作为任务消息或随技能保存 |

## 必须人工判断的差异

### Hook

Claude `PreToolUse` 等 Hook 不保证存在 Codex 等价物。迁移时选择以下之一：

1. 改写为 Codex 命令审批与最小权限规则。
2. 改写为项目 `AGENTS.md` 安全约束。
3. 保留为参考并明确标记不兼容。

禁止仅把 `.claude/settings.json` 改名为 `.codex/config.toml`。

### 后台任务与浏览器

将 `run_in_background`、本地服务器和浏览器打开流程改写为当前 Codex 可用的后台进程、浏览器控制和审批机制。Windows 上启动后台进程时默认隐藏窗口。

### 子代理

仅当技能本身明确要求并行或子代理工作时才调用 `spawn_agent`。不要把 Claude 专属的 `subagent_type` 原样保留。

### Git 与外部副作用

Skill 不得自行扩大授权。创建 issue、push、PR、提交、删除分支、写全局配置等动作必须同时符合用户请求与 Codex 的审批规则。

## 跨技能引用

- `superpowers:writing-plans` 等命名空间引用，若目标以独立 Skill 安装，改为 `$writing-plans`。
- 若插件命名空间对消除冲突仍有价值，可保留或改成连字符命名，但目录名、frontmatter 和引用必须一致。
- 引用不存在的命名代理时，将提示词并入调用技能的资源文件，或创建真正独立且可触发的 Skill。

## 编码

- 保持源文件字节不变。
- 目标 Markdown、YAML 和脚本优先保存为 UTF-8。
- 控制台乱码不等于文件损坏；用显式 UTF-8 读取检查实际内容。

