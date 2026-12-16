---
name: folder-map
description: >-
  Generate or synchronize a zero-dependency, offline-ready macOS Finder-style
  interactive HTML folder map (e.g. 项目结构导览.html) for any project so humans
  can easily understand, search, and inspect files managed by AI agents. Use
  this skill when the user asks to create a visual folder map, project
  structure guide, Finder-style directory overview, or sync an existing folder
  map after adding, renaming, moving, or deleting files.
---

# Folder Map（离线仿访达项目结构导览）

为任意项目生成一份**零外网依赖、双击离线可用、仿 macOS 访达（Finder）列表视图**的交互式结构导览页，并在项目目录变化时增量同步，让人随时看得懂 AI 维护的文件夹。

## 核心设计原则

1. **100% 忠实于真实文件系统**：必须通过扫描脚本采集真实目录树，**绝不凭记忆编造文件，绝不随意合并或遗漏真实文件**。
2. **零外部依赖 & 离线可用**：输出为单个自包含 HTML 文件（不引用任何在线 CDN，自动适配浅色/深色系统主题），断网双击即可用浏览器秒开。
3. **无 Emoji，克制原生视觉**：使用内置干净 SVG 图标与彩色访达圆点标记，保持专业、清爽的 macOS 访达观感。
4. **数据与界面严格分离**：所有目录数据集中在文件 `<script>` 顶部的 `MAP_DATA` JSON 对象里；日常增量更新只需改 `MAP_DATA`，不要破坏下方渲染逻辑。
5. **仓库外信息不混进访达列表**：访达窗口里只放真实存在的文件和文件夹；如有仓库外关联说明（例如密码管理器、外部云控制台等），放入 `MAP_DATA.externalNotes`，渲染在访达窗口下方的独立区域。
6. **绝不泄露敏感信息**：只写文件名、用途概括与大小，严禁把密码、Token、订阅 URL、私钥或手机号等敏感内容写进导览页。

---

## 工作流程

### 1. 扫描真实目录（严禁手猜）

运行本技能自带的扫描脚本采集目标项目的真实目录骨架：

```bash
python3 ./scripts/scan_tree.py <目标项目根目录>
```

- 默认自动忽略 `.git`、`node_modules`、`__pycache__`、`.DS_Store`、`.venv`、`dist`、`build` 等构建缓存目录；如需自定义忽略项，传 `--ignore foo,bar`。
- 如需限制深度，传 `--max-depth 4`（默认 `4`）。
- 如目标项目采用多仓库平级布局（例如父目录下有多个仓库），直接对父目录扫描即可。

### 2. 划分通俗分类标签（3–6 个）

根据项目实际类型设计 3–6 个一眼看懂的彩色标记（`MAP_DATA.tags`），例如：
- 文档/运维项目：`给人看`、`给 AI 的规矩`、`现状与日记`、`配置模板`、`外部规则`
- 代码研发项目：`入口与配置`、`核心源码`、`测试与脚本`、`文档与规范`、`构建与工具`

颜色使用模板内置的语义变量：`var(--c-green)`、`var(--c-blue)`、`var(--c-amber)`、`var(--c-red)`、`var(--c-purple)`、`var(--c-gray)`。

### 3. 生成或增量更新 `项目结构导览.html`

- **首次生成**：
  1. 复制 [resources/template.html](./resources/template.html) 到项目根目录（默认命名 `项目结构导览.html`，如用户指定英文名如 `FOLDER-MAP.html` 则按用户要求）。
  2. 用第 1 步扫描出的真实节点替换模板里的 `MAP_DATA`，为每个文件/目录补充大白话 `short`（6–16 字一眼用途）、`desc`（1–2 句详细说明）、`tag` 和 `meta`（大小或角色标签），更新 `lastUpdated` 为当天日期。
  3. **如项目存在 `AGENTS.md`（或用户同意）**：建议在 `AGENTS.md` 的收尾规范里加一条维护约定——“凡新增、删除、移动或重命名文件/目录，必须同步更新 `项目结构导览.html` 顶部的 `MAP_DATA` 清单”。

- **增量同步（已有导览页时）**：
  1. 重新运行 `scan_tree.py` 拿到最新真实文件列表。
  2. 与现有 HTML 中的 `MAP_DATA` 比对：**保留已有且未改名文件的人工润色描述**，补齐新增文件，移除已删文件，更新 `lastUpdated`。
  3. 只修改 `MAP_DATA` 区块，不动下方渲染与交互代码。

### 4. 验收检查（必须执行）

完成写入后，按以下 4 项核对：
1. **语法检查**：提取 HTML 中 `<script>` 内容检查无 JS 语法错误（可用 `node --check` 或浏览器无报错验证）。
2. **1:1 覆盖核对**：确认 `scan_tree.py` 输出的真实文件与 `MAP_DATA` 逐项一致，无遗漏、无已删残留。
3. **交互功能完好**：默认按名称排序、支持文件夹置顶/隐藏文件切换、支持彩色标记筛选高亮、支持点击查看简介以及**再次点击 / 按钮 / `Esc` 取消选中**。
4. **隐私安全**：确认导览页中零明文密钥、零账号隐私。
