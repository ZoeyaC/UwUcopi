# UwUcopi — 开发执行计划

## 概述

13 个阶段，从项目基础设施到最终测试和文档。每个阶段小步推进，独立可验证。

## 依赖关系

```
Phase 0 (基础设施)
  └── Phase 1 (脚手架 & 构建)
        └── Phase 2 (数据模型)
              └── Phase 3 (剪贴板监听)
                    └── Phase 4 (Timeline UI)
                          ├── Phase 5 (置顶/删除/搜索)
                          │     └── Phase 6 (收藏夹)
                          ├── Phase 7 (设置)
                          │     ├── Phase 8 (全局快捷键)
                          │     └── Phase 9 (自动删除) [也依赖 Phase 5+6]
                          └── Phase 10 (UI 打磨)

Phase 11 (测试) — 可与 Phase 10 并行
Phase 12 (文档) — 最终收尾
```

## 各阶段详情

### Phase 0：项目基础设施 ✅ 当前

**目标：** 创建项目文件夹、文档体系、CLAUDE.md、Git

**文件：**
- `dev-logs/` 文件夹
- `docs/requirements.md`
- `docs/technical-spec.md`
- `docs/design-spec.md`
- `docs/development-plan.md`
- `CLAUDE.md`
- `.gitignore`

**验证：** 所有文档就位，Git 初始化完成

---

### Phase 1：项目脚手架 & 构建管线

**目标：** 空 App 编译通过，生成 .app，以菜单栏模式运行

**文件：**
- `Package.swift`
- `Makefile`
- `Sources/UwUcopi/main.swift`
- `Sources/UwUcopi/AppDelegate.swift`
- `Sources/UwUcopi/Views/HeartIcon.swift`
- `Sources/UwUcopi/Resources/heart-outline.pdf`
- `Resources/Info.plist`
- `Resources/UwUcopi.entitlements`
- `Scripts/build-app.sh`

**验证：** `make run` 启动 App，菜单栏出现爱心图标，点击可 Quit

---

### Phase 2：SwiftData 数据模型

**目标：** 定义 ClipItem、ClipFolder、AppSettings，持久化存储

**文件：**
- `Sources/UwUcopi/Models/ClipItem.swift`
- `Sources/UwUcopi/Models/ClipFolder.swift`
- `Sources/UwUcopi/Models/AppSettings.swift`
- `Sources/UwUcopi/Services/DataMigrationService.swift`

**验证：** App 启动后在 `~/Library/Application Support/UwUcopi/` 创建 SQLite 数据库

---

### Phase 3：剪贴板监听

**目标：** 0.5s 轮询检测剪贴板变化，自动存储文字和图片

**文件：**
- `Sources/UwUcopi/Services/ClipboardMonitor.swift`

**验证：** 在任意 App 复制文字/图片，数据库中出现对应 ClipItem

---

### Phase 4：主窗口 Timeline UI

**目标：** 菜单栏点击弹出窗口，时间倒序卡片列表

**文件：**
- `Sources/UwUcopi/Views/MainWindow.swift`
- `Sources/UwUcopi/Views/ContentView.swift`
- `Sources/UwUcopi/Views/TimelineView.swift`
- `Sources/UwUcopi/Views/ClipCard.swift`
- `Sources/UwUcopi/Extensions/Date+Extensions.swift`
- `Sources/UwUcopi/Extensions/NSColor+Extensions.swift`

**验证：** 点击菜单栏图标弹出窗口，显示历史卡片，点击卡片可重新复制

---

### Phase 5：置顶、删除、搜索

**目标：** 卡片交互三件套

**文件：**
- `Sources/UwUcopi/ViewModels/TimelineViewModel.swift`
- `Sources/UwUcopi/Views/PinnedSection.swift`
- `Sources/UwUcopi/Views/SearchBar.swift`

**验证：** 右键菜单可置顶/删除，搜索框实时过滤

---

### Phase 6：收藏夹系统

**目标：** 多文件夹管理收藏内容

**文件：**
- `Sources/UwUcopi/ViewModels/FolderViewModel.swift`
- `Sources/UwUcopi/Views/FolderSidebar.swift`
- `Sources/UwUcopi/Views/FolderDetailView.swift`

**验证：** 创建文件夹、添加/移除内容、查看文件夹内容

---

### Phase 7：设置窗口

**目标：** 保留天数、快捷键、开机启动等设置

**文件：**
- `Sources/UwUcopi/ViewModels/SettingsViewModel.swift`
- `Sources/UwUcopi/Views/SettingsView.swift`
- `Sources/UwUcopi/Services/LaunchAgentManager.swift`

**验证：** 设置窗口可打开，修改保存后生效

---

### Phase 8：全局快捷键

**目标：** 自定义热键从任意位置呼出窗口

**文件：**
- `Sources/UwUcopi/Services/ShortcutManager.swift`

**验证：** 按下快捷键弹出/隐藏窗口，修改快捷键后即时生效

---

### Phase 9：自动删除

**目标：** 根据设置定期清理过期内容

**文件：**
- `Sources/UwUcopi/Services/AutoDeleteService.swift`

**验证：** 过期内容被清理，置顶/收藏内容保留

---

### Phase 10：UI 打磨

**目标：** 完善粉色玻璃质感、动画、细节

**文件：**
- `Sources/UwUcopi/Views/GlassBackground.swift`
- 修改所有 View 进行样式统一

**验证：** UI 与设计规范一致

---

### Phase 11：测试

**目标：** 单元测试 + 边界测试

**文件：**
- `Sources/UwUcopiTests/` 下多个测试文件

**验证：** `swift test` 全部通过

---

### Phase 12：文档完善

**目标：** 更新文档到最终状态

**验证：** 所有文档准确反映最终代码

## 开发日志

每个 Phase 完成后更新 `dev-logs/` 中的日志，记录：
- 完成的具体事项
- 遇到的问题及解决方案
- 下一步计划
- 当前状态

## 注意事项

- 每个 Phase 提交一次 Git
- 不要跳步或并行执行有依赖的 Phase
- 每完成一个 Phase 需验证后再进入下一 Phase
- 遇到问题在日志中详细记录
