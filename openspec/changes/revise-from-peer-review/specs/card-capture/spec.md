# Card Capture Specification (Delta)

## Purpose
MODIFIED 增量契约：补相机用途声明（评审一1 / R01 崩溃），并把识别过程改为异步可取消（评审二 R02）。

## ADDED Requirements

### Requirement: Camera usage permission
app target SHALL 在构建配置中声明相机用途描述（`INFOPLIST_KEY_NSCameraUsageDescription`），使首次请求相机权限时系统可弹出授权提示，不得因缺少用途描述被系统终止。

#### Scenario: First camera access on device
- **WHEN** 用户在物理设备上首次点击「拍照识别」
- **THEN** 系统弹出相机权限提示，应用不崩溃

#### Scenario: Permission denied
- **WHEN** 用户拒绝相机权限后再次点击「拍照识别」
- **THEN** 显示可读的不可用提示与前往设置的引导，不崩溃、不静默失败

## MODIFIED Requirements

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
