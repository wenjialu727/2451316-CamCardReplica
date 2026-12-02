# Design

## 相机能力协议化
`CameraGateway` 暴露 `isCameraAvailable`、`requestAccess()`、`startPreview()` / `stopPreview()`、`capturePhoto()` 与只读的 `previewSession`。视图只依赖协议，不直接持有 `AVCaptureSession` 的业务决策。

## 组合根选择实现
`AppDependencies.makeDefault()` 是唯一读取 `ProcessInfo.arguments` 的地方：
- `-uiTestFakeCamera` → `StubCameraGateway(access: .authorized, isAvailable: true)`
- `-uiTestCameraDenied` → `StubCameraGateway(access: .denied, isAvailable: true)`
- 无参数 → `AVFoundationCameraGateway()`
- `-uiTestStubImport` → `StubPhotoImporter`，否则 `PhotosPickerImporter`

## 合成图像不依赖资源
`StubCameraGateway.makeSyntheticCardImage()` 用 Core Graphics 在内存中绘制 900×540 的类名片图像（白底、深色块、灰色横线），任何测试都不需要图片资源文件。

## 会话启动不阻塞主线程
`startPreview()` / `stopPreview()` 在全局队列执行 `startRunning()` / `stopRunning()`；主线程只做配置与状态切换。

## 权限与不可用状态
权限三态映射为 `.authorized / .denied / .notDetermined`。`.denied` 展示「相机权限被拒绝」与「前往设置」；`.authorized` 但 `isCameraAvailable == false`（模拟器）展示「当前设备没有可用摄像头」并引导相册导入。

## 相册导入不需要权限键
系统 `PhotosPicker` 走进程外 PHPicker，不读取照片库元数据，因此不需要 `NSPhotoLibraryUsageDescription`，这是有意为之。

## 草稿态无副作用
`ScanDraftView` 只展示图像与占位说明，不写仓库、不落盘；重拍直接返回采集入口。
