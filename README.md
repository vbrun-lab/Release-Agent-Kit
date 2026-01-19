# 🚀 Release-Agent-Kit

> **一套专为 Claude Code 等 AI Agent 设计的标准化、自动化版本发布协议。**

**Release-Agent-Kit** 将复杂的软件发布流程（打包、Git 状态管理、打标签、GitHub Release、回滚）抽象为一套标准化的脚本和配置。它让你可以通过一句自然语言指令（如 *"Release version 2.4.0"*) 指挥 AI 完成企业级的发版工作。

## ✨ 核心特性

* **🤖 AI Native**: 专为 LLM 设计的 Skill 描述，Claude 一眼即懂，零幻觉执行。
* **📦 通用打包**: 通过 `.release.env` 配置，支持任意语言/框架项目的打包逻辑。
* **🛡️ 安全回滚**: 提供 `rollback` (仅分支) 和 `rollback-clean` (彻底清理) 双重回滚机制。
* **🔧 环境隔离**: 产物自动输出到 `$HOME/releases/`，不污染代码仓库，无需 Root 权限。
* **✅ 严谨风控**: 自动检测 Git 工作区状态（含 Untracked 文件），防止发布“脏”代码。

## 📂 目录结构

建议将本 Kit 集成到你的项目根目录：

```text
MyProject/
├── .release.env                # [核心] 项目发布配置文件
├── CLAUDE.md                   # [大脑] 告诉 Claude 如何调用此 Kit
├── scripts/
│   ├── package.sh              # [原子脚本] 负责文件复制、压缩、清理
│   └── project_release.sh      # [主控脚本] 编排 Git、GitHub Release 流程
└── ...
```

## 🛠️ 快速接入 (Installation)

### 1. 复制文件

将 `scripts/` 目录和 `.release.env` 复制到你的项目根目录。

### 2. 赋予权限

Bash

```
chmod +x scripts/package.sh scripts/project_release.sh
```

### 3. 修改配置

编辑 `.release.env`，根据你的项目修改以下关键变量：

Bash

```
PROJECT_NAME="MyQuant"
# 需要打包的文件或目录 (空格分隔)
PACKAGE_INCLUDE_PATHS="app strategies config README.md" 
```

## 🤖 如何使用 (AI 模式)

配置好 `CLAUDE.md` 后，直接在 Claude Code 终端输入：

> **"Release version 2.4.0"**

Claude 会自动执行：

1. 读取配置，检查环境。
2. 调用脚本打包文件到 `~/releases/`。
3. 提交代码，打上 `v2.4.0` 标签。
4. 推送并创建 GitHub Release。

> **"Rollback version 2.4.0"**

Claude 会创建一个名为 `rollback-to-v2.4.0` 的安全分支供你检查。

## 💻 命令行使用 (Manual 模式)

你也可以手动运行脚本进行精细控制：

Bash

```
# 完整发布流程
./scripts/project_release.sh full 2.4.0

# 仅打包 (测试用，不产生 Git 记录)
./scripts/project_release.sh package 2.4.0

# 仅提交代码和 Tag
./scripts/project_release.sh git 2.4.0

# 仅创建 GitHub Release (需包已存在)
./scripts/project_release.sh release 2.4.0

# 安全回滚 (创建分支)
./scripts/project_release.sh rollback 2.4.0

# 彻底回滚 (危险：删除线上 Release 和 Tag)
./scripts/project_release.sh rollback-clean 2.4.0
```

## ⚙️ 配置详解 (.release.env)

| **变量名**                  | **说明**                           | **示例**                  |
| --------------------------- | ---------------------------------- | ------------------------- |
| `PROJECT_NAME`              | 项目名称，用于生成文件名           | `MyQuant`                 |
| `ARTIFACT_TEMPLATE`         | 打包产物输出路径                   | `${HOME}/releases/...`    |
| `PACKAGE_INCLUDE_PATHS`     | **[关键]** 需要打包的文件/目录清单 | `src config README.md`    |
| `PACKAGE_CREATE_EMPTY_DIRS` | 需要在包里保留的空目录结构         | `logs/ data/db/`          |
| `PACKAGE_COMMAND`           | 指向打包脚本的路径                 | `bash scripts/package.sh` |

## ⚠️ 最佳实践

1. **Release Notes**: 建议在发布前创建一个 `RELEASE_NOTES_vX.Y.Z.md` 文件，脚本会自动将其内容作为 Release 的描述。
2. **Git Ignore**: 确保将 `releases/` 和 `*.tar.gz` 加入 `.gitignore`，防止产物被意外提交。
3. **GH CLI**: 确保本机已安装并登录 GitHub CLI (`gh auth login`)。

------

*Created for High-Efficiency AI Engineering.*