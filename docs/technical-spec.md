# UwUcopi — 技术规格书

## 技术栈

| 层面 | 技术 | 版本 |
|------|------|------|
| 语言 | Swift | 6.3.2 |
| UI 框架 | SwiftUI + AppKit (混合) | — |
| 数据持久化 | SwiftData | — |
| 包管理 | Swift Package Manager | 6.3.2 |
| 最低系统 | macOS 14 (Sonoma) | — |
| 架构 | arm64 (Apple Silicon) | — |
| 构建 | CLI (`swift build`) | 无 Xcode 依赖 |

## 项目结构

```
COPYHISTORY/
├── Package.swift                    # SPM 包定义
├── Makefile                         # 构建自动化
├── .gitignore
├── CLAUDE.md                        # AI 助手指引
├── docs/                            # 项目文档
│   ├── requirements.md
│   ├── technical-spec.md
│   ├── design-spec.md
│   └── development-plan.md
├── dev-logs/                        # 每日开发日志
├── Sources/
│   ├── UwUcopi/                     # 主可执行目标
│   │   ├── main.swift               # 入口：NSApplication 启动
│   │   ├── AppDelegate.swift        # 生命周期 & 服务编排
│   │   ├── Models/                  # SwiftData 模型
│   │   │   ├── ClipItem.swift
│   │   │   ├── ClipFolder.swift
│   │   │   └── AppSettings.swift
│   │   ├── Services/                # 业务逻辑服务
│   │   │   ├── ClipboardMonitor.swift
│   │   │   ├── AutoDeleteService.swift
│   │   │   ├── ShortcutManager.swift
│   │   │   ├── LaunchAgentManager.swift
│   │   │   └── DataMigrationService.swift
│   │   ├── ViewModels/              # 视图模型
│   │   │   ├── TimelineViewModel.swift
│   │   │   ├── FolderViewModel.swift
│   │   │   └── SettingsViewModel.swift
│   │   ├── Views/                   # SwiftUI 视图
│   │   │   ├── MainWindow.swift
│   │   │   ├── ContentView.swift
│   │   │   ├── TimelineView.swift
│   │   │   ├── ClipCard.swift
│   │   │   ├── SearchBar.swift
│   │   │   ├── PinnedSection.swift
│   │   │   ├── FolderSidebar.swift
│   │   │   ├── FolderDetailView.swift
│   │   │   ├── SettingsView.swift
│   │   │   ├── GlassBackground.swift
│   │   │   └── HeartIcon.swift
│   │   ├── Extensions/              # 扩展
│   │   │   ├── NSColor+Extensions.swift
│   │   │   ├── View+Extensions.swift
│   │   │   └── Date+Extensions.swift
│   │   └── Resources/               # 资源文件
│   │       └── heart-outline.pdf
│   └── UwUcopiTests/                # 单元测试
├── Resources/
│   ├── Info.plist
│   └── UwUcopi.entitlements
└── Scripts/
    └── build-app.sh
```

## 架构设计

### 整体架构

```
AppDelegate (NSApplicationDelegate)
  ├── 持有 NSStatusItem (菜单栏图标)
  ├── 持有 ModelContainer (SwiftData)
  ├── 持有 ClipboardMonitor (剪贴板轮询)
  ├── 持有 ShortcutManager (全局热键)
  ├── 持有 AutoDeleteService (自动清理)
  ├── 持有 LaunchAgentManager (开机启动)
  └── 管理 UwUcopiApp 的 SwiftUI 窗口
       └── ContentView
            ├── SearchBar
            ├── PinnedSection
            ├── FolderSidebar
            └── TimelineView / FolderDetailView
```

### 数据流

```
系统剪贴板 → ClipboardMonitor (0.5s 轮询)
  → 检测 changeCount 变化
  → 读取内容 (主线程)
  → ClipboardActor (后台) 写入 SwiftData
  → TimelineViewModel 通过 @Query 自动更新
  → SwiftUI 视图自动刷新
```

### 线程模型

| 组件 | 线程 | 说明 |
|------|------|------|
| ClipboardMonitor 定时器 | 后台 DispatchQueue | 轮询 changeCount |
| 剪贴板读取 | 主线程 (DispatchQueue.main) | AppKit 要求 |
| 数据写入 | ClipboardActor (ModelActor) | 避免主线程阻塞 |
| AutoDeleteService | 后台 ModelActor | 定时清理不影响 UI |
| SwiftUI 视图 | 主线程 | @Query 自动在主线程更新 |

## 数据模型

### ClipItem

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID (unique) | 主键 |
| contentTypeRaw | String | "text" 或 "image" |
| textContent | String? | 文字内容 |
| imageData | Data? | 图片数据 (externalStorage) |
| createdAt | Date | 首次复制时间 |
| lastCopiedAt | Date | 最近复制时间 (排序依据) |
| isPinned | Bool | 是否置顶 |
| unpinnedAt | Date? | 取消豁免的时间 (用于自动删除倒计时) |
| folders | [ClipFolder] | 所属收藏夹 (多对多) |

### ClipFolder

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID (unique) | 主键 |
| name | String | 文件夹名称 |
| createdAt | Date | 创建时间 |
| items | [ClipItem] | 包含的内容 |

### AppSettings (单例)

| 字段 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| id | String | "singleton" | 单例标识 |
| textRetentionDays | Int | 7 | 文字保留天数 |
| imageRetentionDays | Int | 14 | 图片保留天数 |
| shortcutKeyEquivalent | String | "v" | 快捷键字符 |
| shortcutModifierFlagsRaw | Int | 1048840 | 修饰键 (cmd+shift) |
| launchAtLogin | Bool | true | 开机自启 |
| windowAlwaysOnTop | Bool | false | 窗口置顶 |

## 自动删除逻辑

```
每隔 1 小时执行:
  读取 AppSettings (textRetentionDays, imageRetentionDays)
  对于所有 isAutoDeleteExempt == false 的 ClipItem:
    effectiveAge = now - (unpinnedAt ?? lastCopiedAt)
    retentionDays = contentType == .text ? textRetentionDays : imageRetentionDays
    如果 retentionDays > 0 且 effectiveAge > retentionDays:
      删除该 ClipItem
  保存 ModelContext
```

**豁免判断：** `isPinned == true || !folders.isEmpty`

## 关键 API 依赖

| 框架 | API | 用途 |
|------|-----|------|
| AppKit | `NSPasteboard.general` | 读写剪贴板 |
| AppKit | `NSPasteboard.changeCount` | 检测剪贴板变化 |
| AppKit | `NSStatusBar.system` | 菜单栏图标 |
| AppKit | `NSEvent.addGlobalMonitorForEvents` | 全局热键 |
| AppKit | `NSVisualEffectView` | 玻璃质感背景 |
| ServiceManagement | `SMAppService.loginItem` | 开机启动注册 |
| SwiftData | `@Model`, `@Query`, `ModelContainer` | 数据持久化 |
| SwiftUI | `@Observable`, `@Environment` | 响应式 UI |

## 构建流程

```
make build  → swift build -c release --arch arm64
make app    → build + Scripts/build-app.sh
make run    → app + open .build/UwUcopi.app
make clean  → swift package clean && rm -rf .build/UwUcopi.app
make test   → swift test
```

`build-app.sh` 负责：
1. 创建 `.app/Contents/MacOS/` 目录树
2. 复制编译好的二进制文件
3. 复制 Info.plist 和 Resources
4. Ad-hoc codesign
