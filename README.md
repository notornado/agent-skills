# agent-skills

跨 AI 通用的个人 Agent 技能库（遵循开放的 `SKILL.md` 标准），可同时被 **Antigravity、Codex、Claude Code、Cursor** 等工具识别和调用。

## 已收录技能

| 技能名 | 路径 | 用途 |
| --- | --- | --- |
| `folder-map` | `skills/folder-map/` | 为任意项目生成并持续同步「零外网依赖、仿 macOS 访达样式」的离线交互式项目结构导览页（`项目结构导览.html`），确保人随时看得懂 AI 维护的文件夹 |

## 本地安装（一处维护，所有 AI 共享）

推荐直接用软链接把本仓库的 `skills/<skill-name>` 映射到各 AI 工具的全局技能目录，以后拉取更新自动全工具生效：

```bash
# Antigravity 全局技能目录
mkdir -p ~/.gemini/config/skills
ln -sfn ~/Projects/agent-skills/skills/folder-map ~/.gemini/config/skills/folder-map

# Codex 全局技能目录
mkdir -p ~/.codex/skills
ln -sfn ~/Projects/agent-skills/skills/folder-map ~/.codex/skills/folder-map

# 通用 .agents 标准全局目录（兼容更多工具）
mkdir -p ~/.agents/skills
ln -sfn ~/Projects/agent-skills/skills/folder-map ~/.agents/skills/folder-map
```

Windows（PowerShell）可直接复制对应技能文件夹到各工具的全局 `skills` 目录，或在项目根目录放入 `.agents/skills/folder-map/`。

## 如何调用

装好后，在任意项目里直接用自然语言说：
- “帮我给这个项目生成一份仿访达样式的项目结构导览页。”
- “我刚改了几个文件，帮我同步更新一下 `项目结构导览.html`。”
