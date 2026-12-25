# 糖果小镇（CandyTown）

面向 4–5 岁小朋友的「GTA 式」迷你开放小镇：开着小车跑遍小镇，接上小动物朋友，送她们去蛋糕店、冰淇淋店、玩具店、游乐场……
全程只用**点一点**操作，没有方向键、没有摇杆、没有失败惩罚、没有广告和内购。

## 玩法

- **点地图任意位置** → 小车自动沿马路开过去（点房子 / 小动物 → 开到那家店或她的门口）
- **顶部横幅 + 中文语音** → 告诉孩子去接谁、送去哪家店
- **底部三个大按钮**
  - 📣 喇叭：叭叭～ + 气泡
  - 🌟 带我去：自动导航到当前任务目标（孩子找不到路时点它）
  - 🎨 换颜色：给小车换颜色
- 路边有 ⭐ 可以捡；每送达一位朋友 +1 颗星，每 5 颗星有语音夸奖
- 8 位小动物朋友、14 家小店、没有输赢、没有倒计时

## 目录结构

```
CandyTown/
├── project.yml                  # XcodeGen 工程描述
├── Support/Info.plist           # 横屏、显示名「糖果小镇」等
├── App/
│   ├── CandyTownApp.swift       # SwiftUI 入口 + SpriteView
│   ├── GameScene.swift          # 小镇、小车、任务、HUD 全部逻辑
│   ├── GameWorld.swift          # 网格寻路 + 数据结构
│   ├── Theme.swift              # 粉彩配色表
│   ├── SoundBox.swift           # 内存合成音效 + 中文 TTS 旁白
│   └── Assets.xcassets/         # App 图标
└── .github/workflows/build-ipa.yml   # GitHub Actions 自动出未签名 IPA
```

## 在 GitHub 上编译（推荐）

1. 在 GitHub 新建一个仓库（公开仓库的 macOS Actions 分钟数免费）
2. 把本文件夹里的全部内容（包含 `.github` 和 `App`）推送到 `main` 分支
3. 打开仓库的 **Actions → Build IPA**，push 后会自动运行，也可以手动点 **Run workflow**
4. 构建完成后在该次运行页面底部下载 artifact：`CandyTown-unsigned-ipa`
5. 解压得到 `CandyTown-unsigned.ipa`（未签名）

## 安装到 iPhone

- **TrollStore（推荐，你的 iOS 15.4.1 设备适用）**：把 `CandyTown-unsigned.ipa` 用 TrollStore 打开安装，永久有效，不用签名、不过期
- **免费 Apple ID 签名**：Sideloadly / AltStore / SideStore 导入这个未签名 IPA，用免费个人账号重签后安装；限制是 7 天过期、同时最多 3 个自签 App
- 未签名 IPA 不能直接安装到未越狱、没有 TrollStore 的设备

## 本地 Mac 编译

```bash
brew install xcodegen
xcodegen generate
xcodebuild \
  -project CandyTown.xcodeproj \
  -scheme CandyTown \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  build
```

也可以 `xcodegen generate` 之后直接用 Xcode 打开 `CandyTown.xcodeproj`，连上 iPhone 选择免费个人 Team 运行（Xcode 会自动签名，7 天有效）。

## 想改内容？

| 想改什么 | 位置 |
| --- | --- |
| 店名 / 图标 / 房子颜色 | `App/GameScene.swift` → `makeBlocks()` |
| 小动物名字和位置 | `App/GameScene.swift` → `setupResidents()` |
| 小车颜色列表 | `App/Theme.swift` → `carColors` |
| 车速（默认 320） | `App/GameScene.swift` → `carSpeed` |
| 喇叭 / 任务语音台词 | `startMission()`、`handlePickup()`、`handleDelivery()` |

## 说明

- 画面全部由 `SKShapeNode` + 系统 Emoji 程序化绘制，不依赖外部素材；App 图标在 `Assets.xcassets`
- 语音使用系统自带中文 TTS（`AVSpeechSynthesizer`，`zh-CN`），离线可用
- 工程由 XcodeGen 生成，仓库里不需要放 `.xcodeproj`；首次构建时 Actions 会自动 `brew install xcodegen`
- 主要面向 iPhone 横屏，部署目标 iOS 15.0