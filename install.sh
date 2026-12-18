#!/bin/bash
# 安装：把外接 CHERRY 键盘的 Win/Alt 对调规则装成 LaunchAgent
# 需要：macOS 13+，自带 /usr/bin/hidutil

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LABEL="com.benm1.cherry-win-alt-swap"
BIN_DIR="$HOME/.local/bin"
AGENT_DIR="$HOME/Library/LaunchAgents"
ENTRY="$BIN_DIR/cherry-win-alt-swap"
PLIST="$AGENT_DIR/$LABEL.plist"

echo "==> 安装 $LABEL"

# 1. 准备目录
mkdir -p "$BIN_DIR" "$AGENT_DIR"

# 2. 安装入口脚本
install -m 755 "$SCRIPT_DIR/cherry-win-alt-swap" "$ENTRY"
echo "    入口: $ENTRY"

# 3. 生成 LaunchAgent（ProgramArguments[0] 直接指向同名脚本，
#    这样「登录项与扩展」面板显示的是 cherry-win-alt-swap 而不是 bash）
cat > "$PLIST" <<PLIST_EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$ENTRY</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>StartInterval</key>
    <integer>15</integer>
    <key>ProcessType</key>
    <string>Background</string>
    <key>StandardErrorPath</key>
    <string>/tmp/cherry-win-alt-swap.err</string>
    <key>StandardOutPath</key>
    <string>/tmp/cherry-win-alt-swap.out</string>
</dict>
</plist>
PLIST_EOF
plutil -lint "$PLIST" >/dev/null
echo "    LaunchAgent: $PLIST"

# 4. 加载（先卸载旧实例，幂等）
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "    已加载 LaunchAgent"

# 5. 立即应用一次
"$ENTRY"

# 6. 验证
sleep 1
COUNT=$(/usr/bin/hidutil property --matching '{"VendorID":0x046A,"ProductID":0x0077}' \
    --get "UserKeyMapping" 2>/dev/null | grep -c 'HIDKeyboardModifierMappingSrc' || true)
echo
if [ "$COUNT" -ge 8 ]; then
    echo "✅ 完成：CHERRY 已写入 $COUNT 条规则（Win↔Alt 对调生效）"
else
    echo "⚠️  当前读到 $COUNT 条规则。键盘未连接时这是正常的——插上后 15 秒内会自动应用。"
fi
echo "   卸载：./uninstall.sh"
