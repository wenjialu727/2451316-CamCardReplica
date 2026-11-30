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
系统 SHALL 提供「拍照识别」入口；在无相机环境（模拟器）必须给出明确提示，不得静默失败。

#### Scenario: Simulator has no camera
- **WHEN** 在模拟器上点击「拍照识别」
- **THEN** 显示相机不可用提示并说明真机接入方式

### Requirement: Processing state
识别处理期间 SHALL 展示进行中状态，且同一时刻只处理一个导入任务。

#### Scenario: Concurrent import ignored
- **WHEN** 处理期间再次导入
- **THEN** 当前处理完成后才接受新任务，不产生并发冲突

### Requirement: Failure surfaces as message
管线任一步失败 SHALL 以可读错误消息呈现，不得产生部分保存。

#### Scenario: Undecodable image
- **WHEN** 导入的图像无法解码
- **THEN** 显示识别失败消息且不进入结果页
