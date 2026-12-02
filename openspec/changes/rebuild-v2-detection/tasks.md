# Tasks

## 1. 几何与测试
- [x] 1.1 新增 `Sources/CardCore/QuadGeometry.swift`（clamp / normalizedPoint / moved / isSimple）
- [x] 1.2 新增 `QuadGeometryTests`（6 个用例）

## 2. 检测与矫正服务
- [x] 2.1 新增 `ScanDetection.swift`（协议 + Vision 实现 + stub 实现）
- [x] 2.2 `ScanFlowDependencies` 增加 detector / corrector
- [x] 2.3 组合根解析 `-uiTestDetectedQuad` / `-uiTestDetectionMiss`

## 3. 界面
- [x] 3.1 `ScanDraftView` 检测状态机 + 四边形线框 + 动作按钮
- [x] 3.2 新增 `QuadAdjustView`（四角手柄、重置、取消、确认）
- [x] 3.3 新增 `ScanCorrectedView`

## 4. 接线
- [x] 4.1 `ScanEntryView` 传递 detector / corrector
- [x] 4.2 `project.pbxproj` 注册 4 个新文件

## 5. 测试
- [x] 5.1 T06 检测成功 → 线框 → 确认 → 矫正页
- [x] 5.2 T06b 检测失败 → 整图继续 → 矫正页
- [x] 5.3 T20b 调整页取消保留原 quad

## 6. 规格
- [x] 6.1 创建 `rebuild-v2-detection` 变更（proposal / design / tasks / delta）
- [x] 6.2 `openspec validate --all --strict` 13 passed
