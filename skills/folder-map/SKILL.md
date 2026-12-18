---
name: folder-map
description: >-
  Generate or synchronize a zero-dependency, offline-ready macOS Finder-style
  interactive HTML folder map (e.g. 项目结构导览.html) for any project so humans
  can understand a project, search entries, and open original documents via
  the browser or an optional macOS default-app viewer. Use when the user asks to create a visual folder map, project
  structure guide, Finder-style directory overview, or sync an existing folder
  map after adding, renaming, moving, or deleting files.
---

# Folder Map（离线仿访达项目结构导览）

生成一个仿 macOS 访达（Finder）列表的离线 HTML。点击名称查看用途，点击行内的「打开 ↗」或详情里的「打开原文件」阅读原件。

## 设计与隐私

- 用扫描结果建立目录树。说明忽略范围、深度限制和权限缺口。导览只表示扫描时的结构。
- 生成独立的 HTML，不引入外部资源。保留深色与浅色主题、内置 SVG 图标和彩色标签，不使用 Emoji。
- 数据集中在 `MAP_DATA`。仓库外说明放进 `externalNotes`，与目录列表分开。
- 只写文件名、相对路径、用途概括和必要的元数据。不要在导览里嵌入原文件正文、密码、令牌、订阅地址、私钥或个人身份信息。

## 工作流程

### 1. 扫描真实目录（严禁手猜）

从本文件所在目录定位 `scripts/scan_tree.py`。下面的 `SKILL_DIR` 指本 Skill 的实际目录，`PROJECT_DIR` 指被扫描的真实项目根目录。使用 Python 3.9 或更高版本。

```bash
python3 "$SKILL_DIR/scripts/scan_tree.py" "$PROJECT_DIR"
```

- 默认自动忽略 `.git`、`node_modules`、`__pycache__`、`.DS_Store`、`.venv`、`dist`、`build` 等系统或缓存项。自定义忽略项用 `--ignore foo,bar`。
- 如需限制深度，传 `--max-depth 4`（默认 `4`）。
- 如目标项目采用多仓库平级布局（例如父目录下有多个仓库），直接对父目录扫描即可。

导览与路径必须对应同一根目录。只为普通文件保留扫描出的 `path`，使用相对于根目录的原始路径和正斜杠。不要拼接绝对路径、手填 URL 或预先编码。保留链接标记 `link` 和扫描状态 `scanStatus`，不沿软链接、目录联接或重解析点展开。不为无法读取的项补造路径。

### 2. 划分通俗分类标签（3–6 个）

根据项目实际类型设计 3–6 个一眼看懂的彩色标记（`MAP_DATA.tags`），例如：
- 文档/运维项目：`给人看`、`给 AI 的规矩`、`现状与日记`、`配置模板`、`外部规则`
- 代码研发项目：`入口与配置`、`核心源码`、`测试与脚本`、`文档与规范`、`构建与工具`

颜色使用模板内置的语义变量：`var(--c-green)`、`var(--c-blue)`、`var(--c-amber)`、`var(--c-red)`、`var(--c-purple)`、`var(--c-gray)`。

### 3. 生成或增量更新 `项目结构导览.html`

- **首次生成**：
  1. 复制 [resources/template.html](./resources/template.html) 到项目根目录（默认命名 `项目结构导览.html`，如用户指定英文名如 `FOLDER-MAP.html` 则按用户要求）。
  2. 首次创建页面后再扫描一次，包含导览本身。用扫描出的真实节点替换模板里的 `MAP_DATA`，为每个文件/目录补充大白话 `short`（6–16 字一眼用途）、`desc`（1–2 句详细说明）、`tag` 和 `meta`（大小或角色标签），更新 `lastUpdated` 为当天日期。
  3. **如项目存在 `AGENTS.md`（或用户同意）**，建议在 `AGENTS.md` 的收尾规范里约定目录结构变化时同步更新导览，已有约定无需重复添加。

- **增量同步（已有导览页时）**：
  1. 重新运行 `scan_tree.py` 拿到最新真实文件列表。
  2. 与现有 HTML 中的 `MAP_DATA` 比对：**保留已有且未改名文件的人工润色描述**，补齐新增文件，移除已删文件，更新 `lastUpdated`。
  3. 已支持原文件链接的页面日常只修改 `MAP_DATA`。如果用户要求升级旧导览，保留原界面和描述，按新模板补入文件链接和打开控件，再重新扫描。不要按位置编号复用文件描述，按实际相对路径核对。
  4. 写入脚本前对数据做 JSON 序列化，将尖括号、& 和 Unicode 行分隔符转为 Unicode 转义，避免文件名中出现的标记终止脚本。通过文本节点显示文件名，禁止把文件名当成 HTML。

#### 打开原件的边界

- 用模板的 `fileHref` 校验路径与目录树一致，逐段编码，链接在新标签页打开。不能通过外部地址、父目录跳转或自定义协议打开。只读扫描元数据，不启动本地服务。
- 文件夹、导览自身、链接、特殊文件、部分敏感文件和可执行文件不显示打开按钮。无法预览的格式可能由浏览器下载。页面没有实时文件系统权限，条目变更为软链接、改名或移动后必须重新扫描。只改文件正文时，重新打开原件即可。
- 目录结构是快照。请仅在可信的本地目录内使用原件链接，避免把含私人文件名的导览放进公开仓库。

#### 可选的 macOS 独立入口

用户希望用系统默认应用打开原件时，可在装有 Swift 和 macOS SDK 的 Mac 上为可信导览构建本地应用。先检查相邻文件和脚本。不要把应用程序包加入 Git、云同步目录或公开发布物。Windows 端仍可直接打开 HTML。

- 导览必须保留模板的 `const MAP_DATA = ` 和下一行的 `// END MAP_DATA` 边界。用严格 JSON 写入整个对象，根节点仅一个。保留离线内容安全策略和 `./` 开头的逐段编码链接。不要把任意网页交给此应用。
- 下面两个路径应在同一目录，应用名可换。构建脚本会拒绝覆盖已有入口。若目录已经有对应应用，更新同名 HTML 即可，按 ⌘R 重新载入。首次添加应用后再次扫描。扫描器将 `.app` 标记为 `scanStatus: "package"`，不展开或链接。
- 应用仅允许从本地导览点开清单内的普通文档。按住 ⌥ 点「打开」可在访达中定位。未列入支持格式的普通文件仅在访达中显示。隐藏路径、软链接、别名、包内文件和可执行项不交给系统打开。使用浏览器打开 HTML 时仍走原有链接。

```bash
bash "$SKILL_DIR/scripts/build_macos.sh" "$PROJECT_DIR/项目结构导览.html" "$PROJECT_DIR/项目导览.app"
```

### 4. 验收检查（必须执行）

完成后按以下五项验收。若创建了 macOS 入口，另检查应用签名、实际点击和软链接拦截。

1. 提取 HTML 中 `<script>` 内容检查无 JS 语法错误（可用 `node --check` 或浏览器无报错验证）。
2. 确认 `scan_tree.py` 输出的真实文件与 `MAP_DATA` 逐项一致，无遗漏、无已删残留。
3. 默认按名称排序、支持文件夹置顶/隐藏文件切换、支持彩色标记筛选高亮、支持点击查看简介以及**再次点击 / 按钮 / `Esc` 取消选中**。
4. 确认导览页中零明文密钥、零账号隐私。
5. 实际打开一个子目录文件，核对文件名、目录和内容。检查带空格、中文和 `#` 的路径。打开按钮不得改变当前选中项。切换到文件夹时，详情不得残留上一个文件的链接。
