# Design: Revise From Peer Review

## Context

- 输入：三份同学互评（15 条）+ 现有源码（`Sources/CardCore`、`Sources/CardVision`、`iOS/`、`CardReplica.xcodeproj`）+ 46 卡数据集与 `dataset/ground_truth.json`（v3）。
- 输出：修订后的行为契约（spec deltas）、任务清单（tasks.md）与实现（批次 2–5）。
- 约束：核心逻辑留在 `Sources/CardCore`（与 SwiftUI 无关）；ViewModel `@MainActor + ObservableObject`；本机无 Swift 工具链，构建/测试结论只认 CI。

## Decisions

### D1: 保存事务化（persistence）
- `JSONFileCardRepository` 的 `save` 走「构造候选状态 → 编码 → 原子写 → 成功后提交内存」：先 `encode(insertionOrder + card)` 写到临时快照，成功后才更新 `storage` / `insertionOrder`；任何 `throw` 原样上抛，内存保持调用前状态。
- 撤销掉「先改内存再 persist」的顺序，避免「会话内已保存、重开丢失」。
- `delete` 与 `removeTagFromAllCards` 同样按候选状态写盘成功后再提交（删除图片改为写盘成功后的补偿动作，失败不阻断名片删除）。

### D2: 图片失败不产生悬空引用（persistence + confirmation）
- 组合语义：**卡片 JSON 写失败 → 报错、不保存**；**图片写失败 → 保存无图卡并提示**。
- `ScanConfirmView.saveAndDismiss()` 不再 `try?`：原图/矫正图各自 `do/catch`，失败把对应文件名为 `nil` 并在保存成功后以提示条告知「图片保存失败，已保存无图名片」。
- `ScanConfirmViewModel.save(...)` 保持「仅 repository 成功才置 `saved`」；新增可选提示位承载图片失败信息。

### D3: 异步识别 + 可取消（card-capture）
- `CardVisionService` 的处理内核拆成非隔离同步函数（`VNImageRequestHandler.perform` 是同步阻塞调用），调用侧用 `Task.detached(priority: .userInitiated)` 离开主线程；主线程只做状态切换与 UI 更新。
- 扫描、相册导入、手动框选后重跑三条路径统一走同一异步入口。
- 取消：识别期间暴露取消入口（`isProcessing` 时显示「取消识别」），取消后丢弃结果并回到可重试状态（清 `importItem`，不进入确认页）。
- 结果回填前检查 `Task.isCancelled` 与任务代次（token），避免旧任务覆盖新状态。

### D4: 自动方向纠正（ocr）
- 在四边形裁剪（quad crop）后的图像上做方向投票：对 0/90/180/270 分别 OCR（`recognitionLevel`/语言/`usesLanguageCorrection` 参数完全一致），取平均行置信度最高者作为采用方向。
- 快速路径：0° 平均行置信 ≥ 0.6 直接采用 0°，不跑其余三个方向（控制耗时）。
- 纠正后的图像与文本行进入后续分类/合并；结果携带 `appliedQuarterTurns`（0–3 个 90° 转）供 UI 显示「已自动旋转」标记；`CardDatasetEvaluator` 复用同一函数，使 C45/C46 走相同路径。
- 方向投票在提取之前，且不改变 OCR 层「不做字段归类/纠错」的分层边界。

### D5: 多值手机（data-model + structured-extraction + export）
- `BusinessCard` 增加 `mobile2`、`phone2`，风格与 `email2` 完全一致：Codable、`isEmpty` 参与判定、`searchableFields` 参与搜索、memberwise 初始化器放在 `email2` 前后保持可读（`mobile2` 紧随 `mobile` 之后，`phone2` 紧随 `phone` 之后）。
- `merge()`：第二个同类手机号（`mobile` 已占用时）写入 `mobile2`；`phone` 同理。第三条及以后丢弃（确定性，不无限扩张槽位）。
- `VCardBuilder`：`mobile2` 非空输出第二条 `TEL;TYPE=CELL`，`phone2` 非空输出第二条 `TEL;TYPE=WORK`。
- 兼容性：新增字段在 `Codable` 解码时缺省为空串（自定义 `init(from:)` 或默认值），旧 `cards.json` 可继续加载。

### D6: 分类顺序与词表（structured-extraction）
- `classify()` 语义关键词阶段顺序改为：职位（中文职位词表命中）→ 地址 → 部门 → **公司（后缀匹配优先于职位）** → 人名。实施上以「公司后缀强匹配（如英文 `hasSuffix` 后缀、中文公司后缀）先裁决，再落职位」实现，保证「Summit Financial」→ company。
- `jobTitleTokens` 移除 "Financial"；`companySuffixesEn` 保留 "Financial" 作为公司后缀。
- 验收断言：「Summit Financial」→ company；「Financial Advisor」→ jobTitle（Advisor 命中职位词表且不以公司后缀结尾）；既有中文用例（技术总监、XX科技有限公司）回归不劣化。

### D7: 复核阈值与评估口径（structured-extraction + evaluator）
- 字段级 `needsReview = confidence < 0.5 || wasCorrected`（`wasCorrected` 触发保留，纠错永不静默）。
- `CardDatasetEvaluator` 的卡片级 `cardsFlaggedForReview` 改为「该卡任一字段 `needsReview`」（实现已按此口径，阈值变化后自然生效），不再以「平均置信 < 0.7」判定。
- spec 中 0.7 的描述同步改为 0.5，并写明「阈值依据：46 卡数据集平均行置信 0.6467，0.7 无区分度」。

### D8: 区域调整入口与检测参数（card-detection + confirmation）
- 确认页「识别结果」区新增「调整识别区域」按钮：以当前 `result.cardRect`（检测成功）或 `nil`（检测失败，走默认近全图框）作为 `initialQuad` 打开 `QuadAdjustView`；确认后以新 quad 重跑「透视矫正 → OCR → 提取」，刷新确认页（复用 `applyManualQuad` 逻辑并抽出共享路径）。
- `QuadAdjustView` 默认框 `defaultCentered` 由 10% 内缩改为 2% 内缩（四角 0.02/0.98），减少用户先放大再拖的操作。
- `detectCardRect`：`minimumSize` 0.3→0.15、`minimumAspectRatio` 0.4→0.3、`maximumAspectRatio` 2.5→3.0；`maximumObservations` 保持 1（确定性）。
- 误检控制：检测仍要求四边形且只取最大区域；检测率提升由 CI 数据集统计确认，本机只保证参数与逻辑正确。

### D9: 手动新建（card-holder + confirmation）
- 名片夹导航栏「+」改为菜单或双入口：保留「扫描名片」，新增「手动输入」；手动输入打开与确认页一致的字段表单（空白草稿、`cardRect == nil`、无图片引用）。
- 保存复用 `ScanConfirmViewModel`（同一 `CardRepository` 路径、同一 `canSave` 空卡守卫），不新建第二套保存逻辑。
- UI 测试：新建 → 填写姓名/公司 → 保存 → 列表可见。

### D10: 文档诚实化（docs/README）
- `docs/验证报告.md`：区分三类证据——CI（macOS runner：build/test/数据集评估/模拟器 UI 测试）、模拟器口径、真机未验证；T03–T06/T20 等相机条目改为「模拟器可验证部分通过 + 真机未验证」。
- `docs/黑盒观察记录.md`：基线口径改为「基于课程材料与 App Store 页面的静态基线」；无设备证据的「实测」表述移除或降级为「公开资料推断」。
- `README.md`：评估数字统一表述为「以 CI 最新 artifact 为准」；功能列表补充手动新建、识别区域调整、自动方向纠正、多手机号字段；数字待 CI 新结果后统一替换。
- 已知局限（README 或验证报告择一集中记录）：C29 类 OCR 数字级概率错误（字段级复核兜底）、真机验证为空、黑盒基线为静态口径。

## State Transitions

- 识别：`ScanEntryView` → 后台 Task（检测→矫正→方向投票→OCR）→ 主线程回填 `processedResult/extraction` → 确认页；取消 → 回到可重试态。
- 调整区域：确认页 → `QuadAdjustView(initialQuad)` → 重跑管线 → 刷新确认页（不写仓库）。
- 保存：确认页 → 图片写盘（失败则置空并提示）→ `repository.save`（事务化，失败报错）→ 成功后返回名片夹。
- 手动新建：名片夹「+ → 手动输入」→ 空白表单 → `repository.save` → 返回列表立即可见。

## Risks

- 方向投票使每张图最多 4 次 OCR，评估器 CI 时长上升；以快速路径（0° ≥0.6）与四方向仅在必要时触发来控制。
- 检测参数放宽可能引入误检（背景矩形），CI 数据集上的检测率与字段召回需同时观察，若召回下降应回调参数。
- `BusinessCard` 字段顺序变化要求同步所有 memberwise 调用点（历史坑 8），逐个核对。
- 公司判定前置可能把「XX 设计」类职位/部门误判为公司，以既有单测与数据集回归兜底。

## Verification (CI-owned)

- `swift build` / `swift test`、`CardDatasetEvaluator` 46 卡、`xcodebuild build`、模拟器 UI 测试（含新增手动新建与区域调整场景）全部由 GitHub Actions（macos-15）执行；本机只做 `python scripts/verify_project.py` 静态校验。
