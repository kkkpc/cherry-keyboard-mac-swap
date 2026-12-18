# 樱桃键盘 Mac 对调

让外接 **CHERRY（樱桃）机械键盘** 在 macOS 上把 `Win ↔ Alt` 对调，同时 **MacBook 内置键盘和触控板保持原生**。

> 适用于习惯 Windows 布局、又不想牺牲 MacBook 自身手感的用户。

## 问题

CHERRY 这类 Windows 键盘接到 Mac 后：

- `Win` 键 → 被系统识别成 `Command`
- `Alt` 键 → 被识别成 `Option`

对习惯 Windows 的人，这两个键的位置是反的。而全局改键软件（如 Karabiner）会连 MacBook 内置键盘一起改掉，触控板附近的按键手感也跟着变。

## 方案

利用 macOS 自带的 `hidutil`，**按设备**写入 `UserKeyMapping`：

```bash
hidutil property \
  --matching '{"VendorID":0x046A,"ProductID":0x0077}' \
  --set '{"UserKeyMapping":[
    {"HIDKeyboardModifierMappingSrc":0x7000000E3,"HIDKeyboardModifierMappingDst":0x7000000E2},
    {"HIDKeyboardModifierMappingSrc":0x7000000E2,"HIDKeyboardModifierMappingDst":0x7000000E3},
    {"HIDKeyboardModifierMappingSrc":0x7000000E7,"HIDKeyboardModifierMappingDst":0x7000000E6},
    {"HIDKeyboardModifierMappingSrc":0x7000000E6,"HIDKeyboardModifierMappingDst":0x7000000E7}
  ]}'
```

关键点：**`UserKeyMapping` 是按设备（RegistryID）存储的，不是全局单例。**
带 `--matching` 的写入只影响匹配到的设备，内置键盘完全不动。

## 特性

- ✅ 仅对外接键盘生效，内置键盘/触控板零影响
- ✅ 拔插、重启后自动恢复（LaunchAgent 每 15 秒幂等重放）
- ✅ 零第三方依赖，只用 macOS 自带 `hidutil`
- ✅ 一键安装 / 一键卸载
- ✅ 登录项面板显示正确名字（`cherry-win-alt-swap`，不是 `bash`）

## 安装

```bash
git clone https://github.com/kkkpc/cherry-keyboard-mac-swap.git
cd cherry-keyboard-mac-swap
./install.sh
```

装完立即生效。如果键盘当时没插，插上后 15 秒内自动应用。

## 卸载

```bash
./uninstall.sh
```

## 验证

```bash
# CHERRY 应显示 8 条规则
hidutil property --matching '{"VendorID":0x046A,"ProductID":0x0077}' --get "UserKeyMapping"

# 内置键盘应为空 ()
hidutil property --matching '{"VendorID":0,"ProductID":0,"LocationID":0x31}' --get "UserKeyMapping"
```

**注意**：不带 `--matching` 的 `hidutil property --get "UserKeyMapping"` 永远返回空，不能用来判断设备级映射是否存在。

## 原理说明

### 为什么需要 LaunchAgent

Apple 文档 [TN2450](https://developer.apple.com/library/archive/technotes/tn2450/_index.html) 明确：

> Key remappings are lost when the system is restarted **or if the keyboard service is removed** (for example when the last keyboard is disconnected.)

实测还发现：**重插后 RegistryID 会变**（本次 `0x100245825` → `0x10025e6ea`），映射不会自动跟过去。

所以用一个每 15 秒轮询的 LaunchAgent 幂等重放：

- 设备不在线 → 静默退出
- 已有 8 条规则 → 静默退出
- 否则写入

实测 launchd 拉起的 `hidutil` **不需要** Input Monitoring 权限。

### 为什么不用 Keyshift / Karabiner

- **Keyshift**：作用域只有 App 维度，`profiles[].devices` 不被支持；且依赖 TCC Accessibility 授权，授权被撤即映射回退。
- **Karabiner-Elements**：能做 `device_if`，但体量大、需要系统扩展。

## 适配其他键盘

脚本里的 `MATCH` 是按 CHERRY 的 `VendorID 0x046A / ProductID 0x0077` 写死的。换成你自己的键盘：

```bash
hidutil list --matching '{"PrimaryUsagePage":1,"PrimaryUsage":6}'
```

找到你键盘的 `VendorID` / `ProductID`，修改 `cherry-win-alt-swap` 里的 `MATCH` 变量即可。

## 已知限制

- LaunchAgent 每 15 秒轮询一次，插上键盘后最多 15 秒生效
- 仅在 **macOS 15.7.8 / Apple Silicon (M3 Max)** 上实测
- 仅处理左右 Win / 左右 Alt 四对修饰键；其他键需要自行扩展

## 许可

MIT
