#!/usr/bin/env bash
# ============================================================================
# 在 macOS 上把本工程打成可安装的 IPA
#
# 前置条件
#   1. macOS 13 或更新 + Xcode 15 或更新（先打开一次 Xcode 同意协议、登录 Apple ID）
#   2. XcodeGen：  brew install xcodegen
#   3. Apple ID 已加入 Apple Developer Program，并在 Xcode → Settings → Accounts
#      里登录过，或已在后台创建好 App ID 与描述文件
#
# 用法
#   TEAM_ID=AB12CD34EF bash scripts/build-ipa.sh
#   可选环境变量：
#     CONFIG=Release             构建配置
#     EXPORT_METHOD=development  development | ad-hoc | app-store | enterprise
#
# 产物
#   build/ipa/ChenYuApps.ipa
#
# 说明
#   - iOS 应用只能在 macOS + Xcode 下编译与签名，Windows 无法产出 IPA。
#   - 免费 Apple ID 只能装到自己设备，且 7 天需重签；付费账号可用 Ad Hoc 分发。
# ============================================================================

set -euo pipefail

cd "$(dirname "$0")/.."

TEAM_ID="${TEAM_ID:-}"
CONFIG="${CONFIG:-Release}"
EXPORT_METHOD="${EXPORT_METHOD:-development}"

if [ -z "$TEAM_ID" ]; then
  echo "缺少 TEAM_ID。"
  echo "用法： TEAM_ID=你的10位团队ID bash scripts/build-ipa.sh"
  echo "团队 ID 见 https://developer.apple.com/account → Membership details。"
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "未安装 XcodeGen，请先执行：brew install xcodegen"
  exit 1
fi

if ! xcodebuild -version >/dev/null 2>&1; then
  echo "未检测到 Xcode 命令行工具，请先安装 Xcode 并执行：sudo xcode-select -s /Applications/Xcode.app"
  exit 1
fi

echo "==> 1/3 生成 Xcode 工程"
xcodegen generate

echo "==> 2/3 Archive（$CONFIG，Team $TEAM_ID）"
xcodebuild \
  -project ChenYuApps.xcodeproj \
  -scheme ChenYuApps \
  -configuration "$CONFIG" \
  -destination 'generic/platform=iOS' \
  -archivePath build/ChenYuApps.xcarchive \
  DEVELOPMENT_TEAM="$TEAM_ID" \
  CODE_SIGN_STYLE=Automatic \
  -allowProvisioningUpdates \
  archive

echo "==> 3/3 导出 IPA（$EXPORT_METHOD）"
/usr/libexec/PlistBuddy -c "Set :method $EXPORT_METHOD" ExportOptions.plist

xcodebuild -exportArchive \
  -archivePath build/ChenYuApps.xcarchive \
  -exportPath build/ipa \
  -exportOptionsPlist ExportOptions.plist \
  -allowProvisioningUpdates

echo
echo "==> 完成，产物："
ls -lh build/ipa
echo
echo "安装方式（任选其一）："
echo "  · Xcode → Window → Devices and Simulators → 拖入 .ipa"
echo "  · Apple Configurator"
echo "  · 自签工具（AltStore / Sideloadly，需自己提供 Apple ID）"
