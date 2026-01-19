#!/usr/bin/env bash
# 原子打包脚本：只负责生成 tar.gz
# 依赖：.release.env（由 project_release.sh source）
# 输入：环境变量 VERSION 必须存在

set -euo pipefail

RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
GREEN='\033[0;32m'
NC='\033[0m'

if [ -z "${VERSION:-}" ]; then
  echo -e "${RED}❌ Error: VERSION environment variable is not set.${NC}"
  exit 1
fi

# 允许直接运行 package.sh：若未 source 配置，则尝试 source
if [ -f ".release.env" ]; then
  # shellcheck source=/dev/null
  source ".release.env"
fi

PROJECT_NAME="${PROJECT_NAME:-Project}"
ARTIFACT_TEMPLATE="${ARTIFACT_TEMPLATE:-${HOME}/releases/${PROJECT_NAME}-v%s.tar.gz}"
OUTPUT_FILE="$(printf "${ARTIFACT_TEMPLATE}" "${VERSION}")"

TEMP_DIR_BASE="/tmp"
TEMP_DIR="${TEMP_DIR_BASE}/${PROJECT_NAME}-v${VERSION}"

INCLUDE_PATHS="${PACKAGE_INCLUDE_PATHS:-}"
EMPTY_DIRS="${PACKAGE_CREATE_EMPTY_DIRS:-}"

echo -e "${BLUE}📦 Packaging ${PROJECT_NAME} v${VERSION}${NC}"
echo -e "${YELLOW}   Temp dir : ${TEMP_DIR}${NC}"
echo -e "${YELLOW}   Output   : ${OUTPUT_FILE}${NC}"

# 1) 清理旧临时目录
rm -rf "${TEMP_DIR}"
mkdir -p "${TEMP_DIR}"

# 2) 复制包含内容（目录/文件）
if [ -z "${INCLUDE_PATHS}" ]; then
  echo -e "${YELLOW}⚠️  PACKAGE_INCLUDE_PATHS not set. Nothing to include.${NC}"
else
  echo -e "${BLUE}📁 Including paths...${NC}"
  for p in ${INCLUDE_PATHS}; do
    if [ -e "${p}" ]; then
      # 若是目录，cp -r；若是文件，cp
      if [ -d "${p}" ]; then
        cp -r "${p}" "${TEMP_DIR}/"
      else
        cp "${p}" "${TEMP_DIR}/"
      fi
      echo -e "${GREEN}  ✓ ${p}${NC}"
    else
      echo -e "${YELLOW}  ⚠️ Skip missing: ${p}${NC}"
    fi
  done
fi

# 3) 附带 Release Notes（若存在）
notes_file="$(printf "${RELEASE_NOTES_TEMPLATE:-RELEASE_NOTES_v%s.md}" "${VERSION}")"
if [ -f "${notes_file}" ]; then
  cp "${notes_file}" "${TEMP_DIR}/"
  echo -e "${GREEN}  ✓ Included notes: ${notes_file}${NC}"
else
  echo -e "${YELLOW}  ⚠️ Notes not found: ${notes_file}${NC}"
fi

# 4) 创建空目录结构 + .gitkeep（用于交付包保留目录）
if [ -n "${EMPTY_DIRS}" ]; then
  echo -e "${BLUE}🧱 Creating empty directories...${NC}"
  for d in ${EMPTY_DIRS}; do
    mkdir -p "${TEMP_DIR}/${d}"
    touch "${TEMP_DIR}/${d}/.gitkeep"
    echo -e "${GREEN}  ✓ ${d}${NC}"
  done
fi

# 5) 清理垃圾文件
echo -e "${BLUE}🧹 Cleaning junk files...${NC}"
find "${TEMP_DIR}" -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
find "${TEMP_DIR}" -name ".DS_Store" -delete 2>/dev/null || true

# 6) 创建输出目录并压缩
mkdir -p "$(dirname "${OUTPUT_FILE}")"
tar -czf "${OUTPUT_FILE}" -C "${TEMP_DIR_BASE}" "${PROJECT_NAME}-v${VERSION}"

# 7) 删除临时目录
rm -rf "${TEMP_DIR}"

echo -e "${GREEN}✅ Package created: ${OUTPUT_FILE}${NC}"
