#!/usr/bin/env bash
# op-CI: 应用固件默认设置（IP / 主机名 / 主题 / WiFi / 语言）
# 在源码根目录执行。所有值由环境变量传入：
#   CI_IP CI_NAME CI_THEME CI_SSID CI_WORD CI_WIFI CI_DATE CI_OWNER CI_PACKAGES

set -euo pipefail

: "${CI_IP:?CI_IP required}"
: "${CI_NAME:?CI_NAME required}"
: "${CI_THEME:?CI_THEME required}"
: "${CI_SSID:?CI_SSID required}"
CI_WORD="${CI_WORD:-}"
CI_WIFI="${CI_WIFI:-WIFI-YES}"

# 1. 管理地址：config_generate 与 LuCI 恢复出厂页面
CFG_GEN="./package/base-files/files/bin/config_generate"
if [[ -f "$CFG_GEN" ]]; then
  sed -i "s/192\.168\.[0-9]*\.[0-9]*/${CI_IP}/g" "$CFG_GEN"
  sed -i "s/hostname='[^']*'/hostname='${CI_NAME}'/g" "$CFG_GEN"
fi

FLASH_JS=$(find ./feeds/luci/modules -type f -name "flash.js" 2>/dev/null | head -1 || true)
if [[ -n "$FLASH_JS" ]]; then
  sed -i "s/192\.168\.[0-9]*\.[0-9]*/${CI_IP}/g" "$FLASH_JS"
fi

# 2. 默认主题：替换 LuCI 集合中的 bootstrap
find ./feeds/luci/collections -type f -name "Makefile" -exec \
  sed -i "s/luci-theme-bootstrap/luci-theme-${CI_THEME}/g" {} + 2>/dev/null || true
# 移除在线升级插件（避免默认主题依赖问题）
find ./feeds/luci/collections -type f -name "Makefile" -exec \
  sed -i "/attendedsysupgrade/d" {} + 2>/dev/null || true

# 3. 状态页版本标识：附加构建日期与所有者
SYS_JS=$(find ./feeds/luci/modules -type f -name "10_system.js" 2>/dev/null | head -1 || true)
if [[ -n "$SYS_JS" ]]; then
  sed -i "s/(\(luciversion || ''\))/(\1) + (' \/ ${CI_OWNER}-${CI_DATE}')/g" "$SYS_JS"
fi

# 4. WiFi：识别 ucode（等号格式）与 UCI（空格格式）两种配置
ENCRYPTION="psk2"
[[ -z "$CI_WORD" ]] && ENCRYPTION="none"

WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
[[ -f "$WIFI_UC" ]] && sed -i \
  -e "s/\.ssid='[^']*'/.ssid='${CI_SSID}'/g" \
  -e "s/\.key='[^']*'/.key='${CI_WORD}'/g" \
  -e "s/\.encryption='[^']*'/.encryption='${ENCRYPTION}'/g" \
  "$WIFI_UC"

ROUTER_TOOL="./package/emortal/luci-app-router-tool/root/etc/config/router-tool"
[[ -f "$ROUTER_TOOL" ]] && sed -i \
  -e "s/ssid '[^']*'/ssid '${CI_SSID}'/g" \
  -e "s/key '[^']*'/key '${CI_WORD}'/g" \
  -e "s/encryption '[^']*'/encryption '${ENCRYPTION}'/g" \
  "$ROUTER_TOOL"

# 无 WiFi 变体：关闭无线相关包（覆盖式追加，defconfig 时生效）
if [[ "$CI_WIFI" == "WIFI-NO" ]]; then
  cat >> .config <<'EOF'
CONFIG_PACKAGE_kmod-ath11k=n
CONFIG_PACKAGE_kmod-ath11k-ahb=n
CONFIG_PACKAGE_kmod-ath11k-pci=n
CONFIG_PACKAGE_ath11k-firmware-ipq6018=n
CONFIG_PACKAGE_ath11k-firmware-qcn9074=n
CONFIG_PACKAGE_hostapd-common=n
CONFIG_PACKAGE_wpad-basic-mbedtls=n
CONFIG_PACKAGE_wpad-openssl=n
EOF
fi

# 5. 追加主题与语言到 .config
cat >> .config <<EOF
CONFIG_PACKAGE_luci=y
CONFIG_LUCI_LANG_zh_Hans=y
CONFIG_PACKAGE_luci-theme-${CI_THEME}=y
EOF

# 6. 可选：私有扩展配置与手动传入的包
if [[ -f "../profiles/private.txt" ]]; then
  echo "[apply] 载入 profiles/private.txt"
  cat ../profiles/private.txt >> .config
fi
if [[ -n "${CI_PACKAGES:-}" ]]; then
  printf '%b\n' "$CI_PACKAGES" >> .config
fi

echo "[apply] 默认设置完成: IP=${CI_IP} HOST=${CI_NAME} THEME=${CI_THEME} WIFI=${CI_WIFI}"
