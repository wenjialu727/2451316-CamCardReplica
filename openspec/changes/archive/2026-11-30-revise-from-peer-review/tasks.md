# Tasks: Revise From Peer Review

> 执行纪律：一次只做当前批次，完成后停下等确认；每批一个英文 conventional commit，精确 `git add` 本批文件。
> 本机（Windows，无 Swift 工具链）不执行 `swift build` / `swift test` / `xcodebuild`，构建与测试结论只来自 GitHub Actions（macos-15）。

## Planning
- [x] 逐条核实 15 条互评反馈到源码（proposal.md「反馈核实与证据」）
- [x] 编写 proposal / design / tasks / specs Delta（data-model / structured-extraction / confirmation / card-capture / ocr / card-detection / card-holder / persistence / export）
- [x] 明确归档前置顺序：先归档 build-capture-and-ocr → build-field-extraction-and-confirm → build-persistence-and-export，再 validate/archive 本变更
- [x] 确认实现顺序：权限与持久化 → 识别管线 → 提取规则 → 交互入口 → 文档

## Batch 2: Camera permission & save consistency
- [x] 2.1 `project.pbxproj` app target Debug/Release 两个配置添加 `INFOPLIST_KEY_NSCameraUsageDescription = "用于拍摄名片并识别文字"`；测试 target 不动
- [x] 2.2 `JSONFileCardRepository` 改为「persist 成功后才提交内存」，新增/更新/删除/去标签路径同口径，错误原样上抛
- [x] 2.3 `ScanConfirmView.saveAndDismiss()` 去除 `try?`：图片失败置空引用并提示，卡片仍保存；JSON 失败报错不保存
- [x] 2.4 `CardCoreTests` 补事务化保存与失败路径单测（临时目录 + 注入写失败）：断言「persist 失败时内存不变」「图片失败不产生悬空引用」

## Batch 3: Async pipeline & orientation
- [x] 3.1 Vision 管线移出主线程（非隔离同步内核 + `Task.detached`），扫描/相册/重跑三路径统一异步；识别期提供取消入口，取消回到可重试态
- [x] 3.2 四边形裁剪后 0/90/180/270 四方向 OCR 平均置信投票，快速路径 0° ≥0.6；结果携带 `appliedQuarterTurns`，UI 显示「已自动旋转」
- [x] 3.3 `CardDatasetEvaluator` 复用方向纠正（每卡输出 `appliedQuarterTurns`）；补方向投票单测（决策逻辑纯函数化后单测，真实旋转图由数据集评估覆盖）

## Batch 4: Multi-value phones, classification, review threshold
- [x] 4.1 `BusinessCard` 增 `mobile2`/`phone2`（Codable/`isEmpty`/`searchableFields` 同步）；`merge()` 第二同类值入第二槽位；`VCardBuilder` 输出第二条 TEL；确认页/详情页/搜索同步
- [x] 4.2 分类顺序改为公司后缀判定优先于职位，`jobTitleTokens` 移除 "Financial"；断言 Summit Financial→company、Financial Advisor→jobTitle、中文用例不劣化
- [x] 4.3 字段级 `needsReview` 0.7→0.5（保留 `wasCorrected`）；评估器卡片级本就是「任一字段 needsReview」，阈值变更后即生效；同步单测与 spec 数值

## Batch 5: Region adjust, detection params, manual entry
- [x] 5.1 确认页「调整识别区域」入口：检测框（或 nil）作 `initialQuad` 打开 `QuadAdjustView`，确认后重跑管线刷新确认页；检测成功/失败两路径均可达
- [x] 5.2 `QuadAdjustView` 默认框 10%→2% 内缩；`detectCardRect` `minimumSize` 0.3→0.15、aspect 0.4–2.5→0.3–3.0
- [x] 5.3 名片夹「+ → 手动输入」空白表单（无图片引用），复用 `ScanConfirmViewModel` 保存；补 UI 测试（新建→填写→保存→列表可见）

## Batch 6: Documentation honesty
- [x] 6.1 `docs/验证报告.md` 相机/拍摄条目改为 CI/模拟器/真机未验证三档口径
- [x] 6.2 `docs/黑盒观察记录.md` 基线改为静态基线口径，移除无证据「实测」
- [x] 6.3 `README.md` 评估口径统一为「以 CI 最新 artifact 为准」，功能列表补四项
- [x] 6.4 已知局限集中记录：C29 类数字级 OCR 概率错误、真机验证为空、黑盒基线为静态口径
- [x] 6.5 勾选本 tasks.md 已完成项，spec deltas 与实现对齐

## Batch 7: CI regression fixes (run 46253143533)
- [x] 7.1 `detectCardRect` 加 `minimumConfidence = 0.8`，并抽 `DetectedQuadAcceptance`（置信度 + shoelace 归一化面积 ≥ 0.2）纯函数，不通过返回 nil 走整图回退；补 11 个单测
- [x] 7.2 `rotate()` 改为 CoreGraphics 物理重绘并 `throw rotationFailed`，移除 `createCGImage ?? cgImage` 静默兜底
- [x] 7.3 `CardScanPipelineResult` 增 `orientationConfidences`，评估器逐卡输出四方向实测置信度
- [x] 7.4 README 已知局限补「合成集检测率不代表真实拍摄场景」

## Verification Gates（CI / 实验室回填，本机不勾选）
- [x] `python scripts/verify_project.py` 每批改动后本机通过（静态校验，本机可执行）
- [x] `swift build` / `swift test` 全绿（GitHub Actions run 46366767427）
- [x] `CardDatasetEvaluator` 46 卡评估：检测率 6/46、OCR 召回 88.66%、提取召回 90.38%（263/291）、`cardsFlaggedForReview`=17 新口径产出（run 46366767427）
- [x] `xcodebuild build` + 模拟器 UI 测试（含手动新建、区域调整）通过（run 46366767427）
- [x] 先归档四个历史变更，再 `npx --no-install openspec validate --all --strict` 通过（11 passed / 0 failed，2026-11-30）
- [x] 回填 `docs/验证报告.md` / `README.md` 数字（run 46366767427）
- [x] `openspec archive revise-from-peer-review`（2026-11-30，`--skip-specs`）

## Batch 10–11: 数字回填与 C45 收尾结论
- [x] 10.1 根 `evaluation-report.json` 用 CI artifact 覆盖并注明来源 run（本地引用文件，gitignore）
- [x] 10.2 README / docs 验证报告 / spec / AI 能力边界 / 追踪表 / AI 协作记录指标统一到 run 46366767427
- [x] 10.3 验证报告补 C45 数据集缺陷重建说明
- [x] 11.1 C45 方向判据取证：置信度饱和、宽高比反向、字符数与字段命中峰值指向错误方向，四条候选判据均失效（run 46329747655）
- [x] 11.2 判定 C45 方向判据不实施，作为已知局限记录于 README 与 docs/验证报告.md §5（判对方向仍不离 failures）；「主因为小字识别质量」的判断已被批次 9.2 上采样实验否证，现行结论见 §5「C45 上采样实验」

## 验收说明
- 每个勾选项须附真实证据（CI 日志 / artifact / 静态校验输出）；运行类验证不提前勾选。
- 「与计划的偏差」必须写进每批完成报告，不得静默变更范围。

## Batch 12: UI 反馈最终状态（批次 13 回写）
- [x] 12.1 相机权限拒绝路径：已实现（INFOPLIST_KEY_NSCameraUsageDescription 已声明），未在设备/模拟器上验证（模拟器无相机，UI 测试未覆盖）
- [x] 12.2 双手机号校对页（mobile2/phone2 字段录入）：已实现（BusinessCard 扩展 + 确认页/详情页/搜索同步），未在设备/模拟器上验证（模拟器构建通过，无专项 UI 测试覆盖双手机号场景）
- [x] 12.3 保存失败提示（图片失败不悬空 + JSON 失败报错）：已实现（ScanConfirmView.saveAndDismiss 去除 try?，错误原样上抛），未在设备/模拟器上验证（注入失败路径单测覆盖，UI 层无专项模拟失败场景）
- [x] 12.4 手动旋转 90°：已实现（Orientation correction 为「自动四方向投票 + 手动旋转」组合），未在设备/模拟器上验证（投票决策由单测覆盖，真实旋转照片效果以 CI 数据集口径为准，真机未验证）
