# AI 协作记录

> 记录 AI 编程助手（Codex）在本项目中的协作方式、主要贡献与踩坑。作业要求交付物之一。

## 协作模式

- 本机为 Windows，无法编译 Swift / 运行 iOS 模拟器。AI 在本机完成：规格对照、代码与文档编写、静态校验（`scripts/verify_project.py`）、数据集生成（Python）、OpenSpec 提案与校验（Node）、打包前的清点。
- 编译、单元测试、40+ 张数据集 Vision 实测、模拟器 UI 测试由 GitHub Actions（macOS runner）代跑；AI 通过 REST API 推送（`scripts/push_via_api.py`）并轮询 run 结果，按日志迭代修复。

## 各阶段贡献

- W1–W4 审查：修复 `BusinessCard.searchableFields` 漏 `fax`（与 OpenSpec Delta 不一致）；把验证报告/追踪表/SDD 说明等停留在 W3 的文档推进到 W4 现状。
- 环境修正：纠正 AGENTS.md 对"github.com 被墙 / git 不在 PATH / 无 Node"的误述；修复 `.gitignore` 的 `build-*/` 误伤 `openspec/changes/build-*`（此前三个历史变更从未进版本控制）；修复 package.json 的 openspec 包名（`openspec` → `@fission-ai/openspec`）。
- W5 实现：`JSONFileCardRepository`（Codable JSON 文件 + 原子写 + 损坏回退）、`CardImageStore`（原图/矫正图 PNG 落盘）、`VCardBuilder`（VCF 3.0 导出）；AppDependencies 注入文件仓库；详情页导出入口与真实原图显示；T18 杀进程重开 UI 测试。
- Feature 2/3 补齐：相机拍摄（AVFoundation 权限/预览/快门/重拍）、检测失败时的手动四角框选（QuadAdjustView）、检测边界可视化（CardImageWithBoundary）、手动旋转 90° 方向矫正、标签过滤与全局删标签。
- 数据集：40 → 44 → 46 张，新增 6 张"名片置于背景"的检测样本（含倾斜、偏移、透视畸变、边缘遮挡），使区域检测与透视矫正路径可在 CI 验证（检测率 6/46）。

## 踩坑与修复

- `XCTAssertTrue(try await ...)` 在 autoclosure 中不允许 await → 先 `let` 取结果再断言。
- `XCUIScreen.main.screenshot()` 为 main-actor 隔离 → 截图 helper 加 `@MainActor`。
- 相机/相册导入直接取 `CGImage` 会丢失 EXIF 方向 → 加 `UIImage.normalizedCGImage` 应用 orientation。
- `@preconcurrency import AVFoundation` 规避 AVCaptureSession 非 Sendable 的 Swift 6 并发检查。

## 验证证据

- 静态校验：`python scripts/verify_project.py` 持续 ALL CHECKS PASSED。
- CI 全绿：末轮 run 46366767427（46 张评估 + 模拟器 UI 测试 + 截图导出），六阶段全绿；46 张字段召回 88.66%（258/291）→ 90.38%（263/291），检测率 6/46。
- 验证口径：相机拍摄、实拍检测/矫正、手动拖角点/旋转、导出 vcf 均已实现；其中「入口可达」由模拟器 UI 测试覆盖，相机权限弹窗、预览、快门、实拍照片检测、拖角手感与导出文件内容均未在设备上验证（模拟器无相机）。本仓库不写「实际测试通过」。
