# agent-skills

跨 AI 通用的个人 Agent 技能库（遵循开放的 `SKILL.md` 标准），可同时被 **Antigravity、Codex、Claude Code、Cursor** 等工具识别和调用。

## 已收录技能

| 技能名 | 路径 | 用途 |
| --- | --- | --- |
| `folder-map` | `skills/folder-map/` | 按需生成或同步离线项目导览，支持搜索、查看用途、从任意层级直接打开普通文件 |

## 本地安装（一处维护，所有 AI 共享）

在 macOS 上，从下表选一个适用于客户端的入口。已通过通用目录发现该技能的工具，无需重复安装。

| 使用位置 | 个人技能目录 |
| --- | --- |
| Codex、Antigravity 的通用入口 | `~/.agents/skills/` |
| Codex 专用入口 | `~/.codex/skills/` |
| Antigravity 专用入口 | `~/.gemini/config/skills/` |
| Claude Code | `~/.claude/skills/` |

示例假设仓库位于 `~/Projects/agent-skills`，并选择通用入口。如需其他入口，调整 `skill_dir` 即可。

```bash
source_dir="$HOME/Projects/agent-skills/skills/folder-map"
skill_dir="$HOME/.agents/skills"
target="$skill_dir/folder-map"
if [ ! -f "$source_dir/SKILL.md" ]; then
  printf '%s\n' "请检查本地仓库的位置"
elif [ -e "$target" ] || [ -L "$target" ]; then
  printf '%s\n' "保留已有入口 $target"
else
  mkdir -p "$skill_dir" && ln -s "$source_dir" "$target"
fi
```

Windows（PowerShell）可直接复制对应技能文件夹到各工具的全局 `skills` 目录，或在项目根目录放入 `.agents/skills/folder-map/`。

## 如何调用

在项目中用自然语言请求即可。

- “帮我给这个项目生成一份能从列表打开原文件的离线项目导览。”
- “我刚改了几个文件，帮我同步更新一下 `项目结构导览.html`。”

## 打开原文件

把导览保存在被扫描的目录根部。点文件旁的「打开 ↗」或选中后的「打开原文件」即可在浏览器中查看原件。只改正文不必更新导览。增删、移动、改名、改成链接后需要重新扫描。单独发送 HTML 不会附带原文件，部分格式可能由浏览器下载。

需要在 Mac 上调用系统默认应用时，可以为可信的导览构建独立的本地入口。具体见 [folder-map 的 macOS 说明](./skills/folder-map/SKILL.md#可选的-macos-独立入口)。按住 ⌥ 点「打开」在访达中显示文件。应用与 HTML 放在同一目录，源码随技能维护，生成的应用留在本机。

扫描脚本使用 Python 3.9 及以上版本，不扫描文件正文。导览不需要服务器或浏览器插件。更新 Skill 不会自动升级已经生成的 HTML。

## 提交前全量检查

在仓库根目录检查所有改动和新增文件。只暂存本次要发布的源码、模板和说明。涉及 `folder-map` 时，按 [验收检查](./skills/folder-map/SKILL.md#4-验收检查必须执行) 用临时目录测试，生成的导览和应用留在仓库外。

```bash
git status --short --untracked-files=all
git grep --untracked -IilE -e 'BEGIN ([A-Z0-9]+ )*PRIVATE KEY' -e '(token|password|secret|api[_-]?key)"?[[:space:]]*[:=][[:space:]]*[^[:space:]]+' -- .
git diff --check
git diff
```

暂存后复查完整提交内容。下列命令依次列出暂存区的全部文件、已被跟踪却命中忽略规则的文件、可能含密钥的文件，再检查并显示本次提交的差异。

```bash
git ls-files --cached
git ls-files --cached --ignored --exclude-standard
git grep --cached -IilE -e 'BEGIN ([A-Z0-9]+ )*PRIVATE KEY' -e '(token|password|secret|api[_-]?key)"?[[:space:]]*[:=][[:space:]]*[^[:space:]]+' -- .
git diff --cached --check
git diff --cached
```

`.gitignore` 对已经跟踪的文件无效。`git grep` 只列出命中的文件名，无匹配时返回 1。逐个核对命中项，确认没有真实凭据、订阅地址、个人路径、私有配置或编译产物后再提交。关键词扫描只提供线索，二进制文件和新加入的文件也要人工核对。
