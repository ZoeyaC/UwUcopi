# UwUcopi (◕ᴗ◕✿)

> macOS 原生剪贴板管理器 — 粉色玻璃质感，菜单栏常驻

UwUcopi 是一款轻量级的 macOS 剪贴板管理工具。它安静地驻留在菜单栏，自动记录你复制的文字和图片，随时回溯、搜索、置顶常用内容。

## ✨ 功能

- **自动记录** — 后台静默监听剪贴板，文字和图片自动保存
- **时间线浏览** — 卡片式展示，最新在上，点击即可重新复制
- **内容置顶** — 把常用内容固定在顶部，永不丢失
- **收藏文件夹** — 自定义分类，整理重要内容
- **关键词搜索** — 实时过滤，大小写不敏感
- **自动清理** — 文字和图片分别设置保留天数，到期自动删除
- **全局快捷键** — 默认 `⌘⇧V` 弹出/隐藏窗口，可自定义
- **窗口置顶** — 一键让窗口始终浮在最上层
- **开机自启** — 使用 macOS 原生 SMAppService，设置内可开关
- **深色模式** — 自动适配系统明暗主题

## 📸 预览

[UwUcopiscreenshot.tiff](https://github.com/user-attachments/files/29654346/UwUcopiscreenshot.tiff)
png)

## 🔧 系统要求

- macOS 14 (Sonoma) 及以上
- Apple Silicon (arm64)

## ⌨️ 快捷键

| 快捷键 | 功能 |
|--------|------|
| `⌘⇧V` | 弹出/隐藏窗口（默认，可自定义） |
| `⌘F` | 聚焦搜索框 |
| `Esc` | 关闭窗口 |

## 🛠 构建

```bash
# 编译
make build

# 打包 .app
make app

# 编译并运行
make run

# 清理构建产物
make clean
```

**无需 Xcode** — 纯 Swift Package Manager 构建。

## 🏗 技术栈

- **语言:** Swift 6
- **UI:** SwiftUI + AppKit
- **数据:** SwiftData + SQLite
- **构建:** Swift Package Manager
- **无第三方依赖** — 全部使用 Apple 原生框架

## 📁 项目结构

```
Sources/UwUcopi/
├── main.swift              # 应用入口
├── AppDelegate.swift       # 应用生命周期、服务管理
├── Models/
│   ├── ClipItem.swift      # 剪贴板条目模型
│   ├── ClipFolder.swift    # 收藏文件夹模型
│   └── AppSettings.swift   # 设置单例
├── Services/
│   ├── ClipboardMonitor.swift   # 剪贴板轮询
│   ├── AutoDeleteService.swift  # 自动清理
│   ├── ShortcutManager.swift    # 全局快捷键
│   └── LaunchAgentManager.swift # 开机启动
└── Views/
    ├── ContentView.swift    # 根布局
    ├── ClipCard.swift       # 历史卡片
    └── SettingsView.swift   # 设置界面
```

## 📄 开源协议

MIT License — 详见 [LICENSE](LICENSE)

---

Made with (◕ᴗ◕✿) by [UwUcopi Dev](https://github.com/UwUcopi)
