# Tasks: Build Capture & OCR

## Planning
- [x] 编写 proposal / design / tasks / specs Delta
- [x] 锁定参考版本 8.65.0 与 OCR 引擎决策（Vision 主选 / ML Kit 备选），同步 spec.md 与黑盒观察记录
- [x] 数据集 v2 扩充至 40 张（C31–C40：旋转/低照度/英文竖版/双语竖版/最简缺字段）并全量校验

## Data Model (CardCore)
- [x] OcrResult / OcrResult.Line / OcrResult.NormalizedRect（Codable/Sendable）
- [x] OcrResultTests（空态/拼接/平均置信度/Codable 往返/归一化框）

## Vision Pipeline (iOS/)
- [x] CardVisionService.detectCardRect（VNDetectRectanglesRequest）
- [x] CardVisionService.perspectiveCorrect（CIPerspectiveCorrection）
- [x] CardVisionService.recognizeText（zh-Hans + en-US，usesLanguageCorrection=false）
- [x] CardVisionService.process（完整管线 + 中间态返回）

## Capture & Result UI (iOS/)
- [x] ScanEntryView：PhotosPicker 相册导入真实接入，相机入口提示真机
- [x] ScanResultView：原图/矫正图/OCR 行级文本与置信度（T07 中间态展示）
- [x] pbxproj 登记新文件（OcrResult/CardVisionService/ScanResultView）

## Verification Gates（实验室 Mac 回填）
- [ ] `swift test`（新增 OcrResultTests 全绿）
- [ ] `xcodebuild build-for-testing` 通过
- [ ] 模拟器相册导入端到端（T05→T06→T07）人工/UI 验证
- [ ] 40 张数据集 Vision 字段级准确率统计回填验证报告 §4
- [ ] `npx openspec@1.13.2 validate` 通过
- [ ] 回填验证报告并归档本变更

## 验收说明
- [ ] 每个勾选项须附真实证据（日志/报告/截图）；代码已写入，运行类验证待 Mac。
