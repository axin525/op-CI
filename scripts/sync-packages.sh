#!/usr/bin/env bash
# op-CI: 同步第三方主题与插件到源码树
# 在源码根目录执行；参数：源码目录（默认当前目录）

set -euo pipefail

SOURCE_DIR="${1:-.}"
cd "$SOURCE_DIR"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

# 移除源码 feeds 中同名目录，避免与第三方版本冲突
drop_from_feeds() {
  local name="$1"
  local dirs
  dirs=$(find ./feeds -maxdepth 4 -type d -iname "*${name}*" 2>/dev/null || true)
  [[ -z "$dirs" ]] && return 0
  while IFS= read -r d; do
    [[ -n "$d" ]] && rm -rf "$d" && echo "[drop] $d"
  done <<< "$dirs"
}

# 从 GitHub 仓库提取指定子目录到 package/
# 用法: fetch <owner/repo> <branch> <子目录...>
# 例:   fetch anothaDev/luci-theme-vantage main luci-theme-vantage luci-app-vantage
fetch() {
  local repo="$1" branch="$2"
  shift 2
  local clone_dir="$TMP_DIR/${repo//\//_}"

  echo "[fetch] $repo@$branch -> $*"
  git clone --quiet --depth=1 --single-branch --branch "$branch" \
    "https://github.com/${repo}.git" "$clone_dir"

  for subdir in "$@"; do
    drop_from_feeds "$subdir"
    local src="$clone_dir/$subdir"
    if [[ ! -d "$src" ]]; then
      echo "[warn] $subdir not found in $repo" >&2
      continue
    fi
    rm -rf "./package/$subdir"
    cp -a "$src" "./package/$subdir"
  done
}

# 默认主题 vantage（主题 + 配套设置应用）
fetch "anothaDev/luci-theme-vantage" "main" luci-theme-vantage luci-app-vantage

# DNS 分流 mosdns（核心 + LuCI + v2dat 数据生成工具）
fetch "sbwml/luci-app-mosdns" "v5" luci-app-mosdns mosdns v2dat

# 迷你磁盘管理
fetch "4IceG/luci-app-mini-diskmanager" "main" luci-app-mini-diskmanager

# 移除源码自带的旧版 vnstat/vnstati（通用配置使用 2.x）
drop_from_feeds "vnstat"
drop_from_feeds "vnstati"

echo "[sync] 第三方包同步完成"
