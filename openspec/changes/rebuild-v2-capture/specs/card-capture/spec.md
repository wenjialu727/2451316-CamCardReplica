# Card Capture Specification (Delta)

## Purpose
MODIFIED 增量契约：R2 采集层（相机权限引导、无摄像头提示、图像草稿态）。

## MODIFIED Requirements
### Requirement: Camera capture entry
系统 SHALL 提供「拍照识别」入口；在无相机环境（模拟器）必须给出明确提示，不得静默失败。相机权限被拒绝时 SHALL 提供「前往设置」引导；权限已授予但设备无可用摄像头时 SHALL 明确提示改用相册导入。

#### Scenario: Simulator has no camera
- **WHEN** 在模拟器上点击「拍照识别」
- **THEN** 显示相机不可用提示并说明改用相册导入

#### Scenario: Permission denied offers settings shortcut
- **WHEN** 相机权限被拒绝后用户点击「拍照识别」
- **THEN** 展示「相机权限被拒绝」说明与「前往设置」按钮，不得崩溃或静默失败

## ADDED Requirements
### Requirement: Captured image review
拍照或相册导入后，系统 SHALL 先进入图像草稿态：用户可查看已获取的图像并选择重拍 / 重新选择或继续。草稿态 SHALL NOT 写入仓库，也不产生任何持久化数据。

#### Scenario: Use captured photo enters draft
- **WHEN** 用户在相机确认态点击「使用照片」
- **THEN** 进入图像草稿页，展示图像与「检测与矫正将在 R3 接入」说明

#### Scenario: Retake returns to capture entry
- **WHEN** 用户在图像草稿页点击「重拍 / 重新选择」
- **THEN** 返回采集入口页，仓库与本地文件均无新增数据
