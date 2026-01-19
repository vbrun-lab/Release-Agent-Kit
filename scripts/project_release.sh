#!/usr/bin/env bash
# 通用项目发布脚本（Unified Release Script）
# 用法：
#   scripts/project_release.sh full 2.4.0
#   scripts/project_release.sh package 2.4.0
#   scripts/project_release.sh git 2.4.0
#   scripts/project_release.sh release 2.4.0
#   scripts/project_release.sh rollback 2.4.0
#   scripts/project_release.sh rollback-clean 2.4.0   # (危险) 删除 GitHub release/tag

set -euo pipefail

RED='\033[0;31m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m'

CONFIG_FILE=".release.env"

if [ ! -f "${CONFIG_FILE}" ]; then
  echo -e "${RED}❌ Missing ${CONFIG_FILE} in repo root.${NC}"
  exit 1
fi

# shellcheck source=/dev/null
source "${CONFIG_FILE}"

ACTION="${1:-}"
VERSION="${2:-}"

if [ -z "${ACTION}" ]; then
  echo -e "${YELLOW}Usage:${NC}"
  echo "  $0 full 2.4.0"
  echo "  $0 package 2.4.0"
  echo "  $0 git 2.4.0"
  echo "  $0 release 2.4.0"
  echo "  $0 rollback 2.4.0"
  echo "  $0 rollback-clean 2.4.0"
  exit 1
fi

if [ "${ACTION}" != "rollback" ] && [ "${ACTION}" != "rollback-clean" ] && [ -z "${VERSION}" ]; then
  echo -e "${RED}❌ Missing version. Example: $0 full 2.4.0${NC}"
  exit 1
fi

if [ ! -d ".git" ]; then
  echo -e "${RED}❌ Not a git repo (no .git). Run in repo root.${NC}"
  exit 1
fi

PROJECT_NAME="${PROJECT_NAME:-Project}"
MAIN_BRANCH="${MAIN_BRANCH:-main}"
TAG_PREFIX="${TAG_PREFIX:-v}"

function ensure_tools() {
  command -v git >/dev/null 2>&1 || { echo -e "${RED}❌ git not found${NC}"; exit 1; }
  command -v gh  >/dev/null 2>&1 || { echo -e "${RED}❌ gh not found${NC}"; exit 1; }
}

function run_package() {
  echo -e "${BLUE}▶ Package step...${NC}"
  export VERSION
  if [ -z "${PACKAGE_COMMAND:-}" ]; then
    echo -e "${RED}❌ PACKAGE_COMMAND not set in ${CONFIG_FILE}${NC}"
    exit 1
  fi

  # 预创建输出目录（避免权限/路径问题）
  local out_file
  out_file="$(printf "${ARTIFACT_TEMPLATE}" "${VERSION}")"
  mkdir -p "$(dirname "${out_file}")"

  echo -e "${YELLOW}$ ${PACKAGE_COMMAND}${NC}"
  eval "${PACKAGE_COMMAND}"
}

function worktree_has_changes() {
  # 包含：unstaged / staged / untracked
  if ! git diff --quiet; then return 0; fi
  if ! git diff --cached --quiet; then return 0; fi
  if [ -n "$(git ls-files --others --exclude-standard)" ]; then return 0; fi
  return 1
}

function run_git_step() {
  echo -e "${BLUE}▶ Git step...${NC}"
  local tag="${TAG_PREFIX}${VERSION}"
  local commit_msg
  local tag_msg

  commit_msg="$(printf "${COMMIT_MESSAGE_TEMPLATE}" "${VERSION}")"
  tag_msg="$(printf "${TAG_MESSAGE_TEMPLATE}" "${VERSION}")"

  if worktree_has_changes; then
    echo -e "${YELLOW}⚠️ Worktree not clean. Committing all changes...${NC}"
    git add -A
    git commit -m "${commit_msg}" || {
      echo -e "${YELLOW}⚠️ No changes to commit. Skipping commit.${NC}"
    }
  else
    echo -e "${GREEN}✓ Worktree clean${NC}"
  fi

  if git rev-parse "${tag}" >/dev/null 2>&1; then
    echo -e "${YELLOW}⚠️ Tag ${tag} exists. Skipping tag creation.${NC}"
  else
    git tag -a "${tag}" -m "${tag_msg}"
    echo -e "${GREEN}✓ Tag created: ${tag}${NC}"
  fi

  echo -e "${BLUE}🚀 Pushing branch and tag...${NC}"
  git push origin "${MAIN_BRANCH}"
  git push origin "${tag}"
}

function run_release_step() {
  echo -e "${BLUE}▶ GitHub Release step...${NC}"
  ensure_tools

  local tag="${TAG_PREFIX}${VERSION}"
  local file
  local notes
  local title

  file="$(printf "${ARTIFACT_TEMPLATE}" "${VERSION}")"
  notes="$(printf "${RELEASE_NOTES_TEMPLATE}" "${VERSION}")"
  title="$(printf "${RELEASE_TITLE_TEMPLATE}" "${VERSION}")"

  if [ ! -f "${file}" ]; then
    echo -e "${RED}❌ Artifact not found: ${file}${NC}"
    exit 1
  fi

  echo -e "${YELLOW}Using artifact: ${file}${NC}"

  # 若 notes 存在用 notes-file，否则 generate-notes
  if [ -f "${notes}" ]; then
    gh release create "${tag}" "${file}" \
      --title "${title}" \
      --notes-file "${notes}"
  else
    gh release create "${tag}" "${file}" \
      --title "${title}" \
      --generate-notes
  fi

  echo -e "${GREEN}✅ Release published: ${tag}${NC}"
}

function run_rollback_branch() {
  ensure_tools
  local tag="${TAG_PREFIX}${VERSION}"
  local branch="rollback-to-${tag}"

  echo -e "${BLUE}▶ Rollback (safe) step...${NC}"
  echo -e "${YELLOW}Will create branch ${branch} from tag ${tag}${NC}"

  if ! git rev-parse "${tag}" >/dev/null 2>&1; then
    echo -e "${RED}❌ Tag does not exist: ${tag}${NC}"
    exit 1
  fi

  if git show-ref --verify --quiet "refs/heads/${branch}"; then
    echo -e "${YELLOW}⚠️ Branch already exists: ${branch}. Checking out...${NC}"
    git checkout "${branch}"
  else
    git checkout -b "${branch}" "${tag}"
  fi

  echo -e "${GREEN}✅ Now on branch: ${branch}${NC}"
  echo -e "${YELLOW}Next: verify, then merge into ${MAIN_BRANCH} if needed.${NC}"
}

function run_rollback_clean() {
  ensure_tools
  local tag="${TAG_PREFIX}${VERSION}"

  echo -e "${RED}⚠️ DANGEROUS: rollback-clean will delete GitHub Release and remote tag: ${tag}${NC}"
  echo -e "${YELLOW}Type YES to continue:${NC}"
  read -r confirm
  if [ "${confirm}" != "YES" ]; then
    echo -e "${YELLOW}Aborted.${NC}"
    exit 0
  fi

  gh release delete "${tag}" -y || true
  git push --delete origin "${tag}" || true
  git tag -d "${tag}" || true

  echo -e "${GREEN}✅ rollback-clean done for ${tag}${NC}"
}

case "${ACTION}" in
  full)
    run_package
    run_git_step
    run_release_step
    ;;
  package)
    run_package
    ;;
  git)
    run_git_step
    ;;
  release)
    run_release_step
    ;;
  rollback)
    if [ -z "${VERSION}" ]; then
      echo -e "${RED}❌ Missing version. Example: $0 rollback 2.4.0${NC}"
      exit 1
    fi
    run_rollback_branch
    ;;
  rollback-clean)
    if [ -z "${VERSION}" ]; then
      echo -e "${RED}❌ Missing version. Example: $0 rollback-clean 2.4.0${NC}"
      exit 1
    fi
    run_rollback_clean
    ;;
  *)
    echo -e "${RED}❌ Unknown action: ${ACTION}${NC}"
    exit 1
    ;;
esac
