#!/bin/bash
# 卸载：移除 LaunchAgent 并清除设备级映射

set -euo pipefail

LABEL="com.benm1.cherry-win-alt-swap"
BIN_DIR="$HOME/.local/bin"
AGENT_DIR="$HOME/Library/LaunchAgents"
ENTRY="$BIN_DIR/cherry-win-alt-swap"
PLIST="$AGENT_DIR/$LABEL.plist"

echo "==> 卸载 $LABEL"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$PLIST" "$ENTRY"
echo "    已删除 LaunchAgent 与入口脚本"

# 清除当前会话的映射（设备不在线时会静默失败，无害）
/usr/bin/hidutil property --matching '{"VendorID":0x046A,"ProductID":0x0077}' \
    --set '{"UserKeyMapping":[]}' 2>/dev/null || true
echo "    已清除 CHERRY 的设备级映射"

echo "✅ 卸载完成。内置键盘始终未受影响。"
