# Card Capture Specification

## Purpose
规定名片数字化入口（Feature 2）：提供相册导入与拍照两条入口，识别处理期间展示进行态并允许取消，管线任一步失败时以可读错误呈现且不产生部分保存。

## Requirements

### Requirement: Photo library import
系统 SHALL 提供从系统相册选择名片图像进入识别工作流的能力（PhotosPicker），导入后自动触发检测→矫正→OCR 管线。

#### Scenario: Import triggers pipeline
- **WHEN** 用户在扫描页从相册选择一张名片图片
- **THEN** 自动执行名片区域检测、透视矫正与 OCR，并展示中间态结果页

### Requirement: Camera capture entry
系统 SHALL 提供「拍照识别」入口；在无相机环境（模拟器）必须给出明确提示，不得静默失败。相机权限被拒绝时 SHALL 提供「前往设置」引导；权限已授予但设备无可用摄像头时 SHALL 明确提示改用相册导入。

#### Scenario: Simulator has no camera
- **WHEN** 在模拟器上点击「拍照识别」
- **THEN** 显示相机不可用提示并说明改用相册导入

#### Scenario: Permission denied offers settings shortcut
- **WHEN** 相机权限被拒绝后用户点击「拍照识别」
- **THEN** 展示「相机权限被拒绝」说明与「前往设置」按钮，不得崩溃或静默失败

### Requirement: Processing state
识别处理期间 SHALL 展示进行中状态，且同一时刻只处理一个导入任务；识别 SHALL 在主线程之外执行，并在处理期间提供取消入口。

#### Scenario: Concurrent import ignored
- **WHEN** 处理期间再次导入
- **THEN** 当前处理完成后才接受新任务，不产生并发冲突

#### Scenario: Large image keeps UI responsive
- **WHEN** 导入一张大尺寸照片
- **THEN** 识别期间界面仍可响应，显示「识别中…」与取消入口，不出现长时间无响应的冻结

#### Scenario: Cancel returns to retryable state
- **WHEN** 用户在识别过程中点击取消
- **THEN** 本次识别结果被丢弃，界面回到可重新导入/重拍的状态，不进入确认页、不写入任何数据

### Requirement: Failure surfaces as message
管线任一步失败 SHALL 以可读错误消息呈现，不得产生部分保存。

#### Scenario: Undecodable image
- **WHEN** 导入的图像无法解码
- **THEN** 显示识别失败消息且不进入结果页

### Requirement: Camera usage permission
app target SHALL 在构建配置中声明相机用途描述（`INFOPLIST_KEY_NSCameraUsageDescription`），使首次请求相机权限时系统可弹出授权提示，不得因缺少用途描述被系统终止。

#### Scenario: First camera access on device
- **WHEN** 用户在物理设备上首次点击「拍照识别」
- **THEN** 系统弹出相机权限提示，应用不崩溃

#### Scenario: Permission denied
- **WHEN** 用户拒绝相机权限后再次点击「拍照识别」
- **THEN** 显示可读的不可用提示与前往设置的引导，不崩溃、不静默失败

### Requirement: Captured image review
拍照或相册导入后，系统 SHALL 先进入图像草稿态：用户可查看已获取的图像并选择重拍 / 重新选择或继续。草稿态 SHALL NOT 写入仓库，也不产生任何持久化数据。

#### Scenario: Use captured photo enters draft
- **WHEN** 用户在相机确认态点击「使用照片」
- **THEN** 进入图像草稿页，展示图像与「检测与矫正将在 R3 接入」说明

#### Scenario: Retake returns to capture entry
- **WHEN** 用户在图像草稿页点击「重拍 / 重新选择」
- **THEN** 返回采集入口页，仓库与本地文件均无新增数据
