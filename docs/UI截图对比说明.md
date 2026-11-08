# UI 截图对比说明（W6）

> 作业 Week 6 要求「UI screenshot comparison」。本文件记录复刻应用的界面截图清单；
> 与 CamCard 参考应用的逐屏对比需在实验室真机上补做（当前无 iPhone / CamCard 参考截图）。

## 截图来源

- 设备：iPhone 16 Pro 模拟器（CI macOS runner）
- 生成方式：XCUITest `testCaptureScreenshotsForReview`，随 CI 上传为 `ui-screenshots` artifact
- 最新含截图的 CI：run 42363580736（五阶段全绿）

## 界面清单（docs/screenshots/）

| 文件 | 界面 | 关键元素 |
|---|---|---|
| 01-card-holder-empty.png | 名片夹空态 | 空态提示 + 扫描入口 |
| 02-card-holder-seeded.png | 名片夹列表 | 列表摘要 + 标签过滤栏 |
| 03-card-holder-search.png | 搜索过滤 | 搜索框 + 过滤结果 |
| 04-card-holder-tag-filter.png | 标签过滤 | 按标签筛选 |
| 05-card-detail.png | 名片详情 | 原图 + 字段 + 标签 + 备注 |
| 06-card-detail-edit.png | 编辑态 | 带字段名的编辑表单 |
| 07-card-detail-delete-confirm.png | 删除确认 | 删除确认对话框 |
| 08-scan-entry.png | 扫描页 | 相册导入 + 拍照入口 |
| 09-scan-confirm.png | 识别确认 | 原图/矫正图 + 字段复核 + 底部操作栏 |
| 10-raw-ocr.png | OCR 中间态 | 行级原始文本 + 置信度 |

## 与参考应用对比

| 维度 | 状态 |
|---|---|
| 复刻界面截图 | 已采集（上表 10 张） |
| 与 CamCard 8.65.0 逐屏对比 | 待实验室真机（当前无 iPhone，无法采集参考截图） |

## 已知未覆盖界面

- 相机预览 / 拍摄 / 重拍（模拟器无摄像头，需真机）
- 手动四角框选（仅检测失败时出现，模拟器难自动触发；需真机实拍）
- 系统相册选择器、系统文件导出器（系统 UI，非本应用界面）
