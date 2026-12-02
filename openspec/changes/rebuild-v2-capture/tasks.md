# Tasks

## 1. 相机与导入
- [x] 1.1 新增 `CameraGateway` 协议与 `CameraAuthorization`
- [x] 1.2 实现 `AVFoundationCameraGateway`（权限三态、预览、快门、continuation 桥接）
- [x] 1.3 实现 `StubCameraGateway` 与内存合成名片图
- [x] 1.4 新增 `PhotoImporting` 协议与真实 / stub 导入实现

## 2. 采集界面
- [x] 2.1 新增 `ScanEntryView`（拍照 / 相册导入 / 模拟器提示）
- [x] 2.2 新增 `CameraCaptureView`（权限拒绝引导、预览、快门、确认态、取消）
- [x] 2.3 新增 `ScanDraftView`（图像草稿与 R3 说明）
- [x] 2.4 删除 `ScannerPlaceholderView` 与旧 `ScanEntryView` / `CameraCaptureView`

## 3. 接线
- [x] 3.1 `AppDependencies` 构造 `ScanFlowDependencies` 并解析 launch arguments
- [x] 3.2 `CardListView` 注入扫描流依赖并跳转 `ScanEntryView`
- [x] 3.3 `project.pbxproj` 注册 5 个新文件、移除 3 个被删文件

## 4. 测试
- [x] 4.1 T02 改为断言采集入口按钮
- [x] 4.2 新增 T03 权限拒绝引导、T04 拍摄进草稿、T05 导入进草稿、T20a 取消不残留

## 5. 规格
- [x] 5.1 创建 `rebuild-v2-capture` 变更（proposal / design / tasks / delta）
- [x] 5.2 `openspec validate --all --strict` 12 passed
