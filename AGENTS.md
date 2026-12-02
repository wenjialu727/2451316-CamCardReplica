# AGENTS.md —— Codex / AI 助手无缝衔接手册

> 第一入口。任何 AI 编程助手开始工作前先读本文件，再读 PROJECT_RULES.md。
> 本文件由人工维护，随工程演进更新；当前版本对应 2026-11-08（W6 完结，CI 全绿）。

## 0. 一句话定位

同济大学移动应用开发课程（42040101）作业1：100% 黑盒复刻 CamCard「名片数字化与联系人管理」功能切片的 iOS 工程。规格驱动开发（SDD + OpenSpec + TRAE 风格）。W1 规格、W2 骨架、W3 Vision 管线、W4 结构化提取与人工校验、W5 本地持久化与联系人导出、W6 功能闭环与验收均已完成且 CI 全绿（末轮 run 46366767427，2026-11-30）；**主线开发已收尾，剩余为三项待验证项**（见 §3）。

## 1. 作业目标与硬约束

- 截止 2026/11/8 23:59，Canvas 单文件上传，命名 2451316-xxx（本工程根即打包根目录）。
- 10 个功能点（必须端到端）：① 名片夹首页 ② 拍摄与相册导入 ③ 名片区域检测与图像矫正 ④ OCR ⑤ 结构化字段提取 ⑥ 识别确认与人工修正 ⑦ 保存与详情页 ⑧ 搜索与基础管理（标签/备注） ⑨ 本地持久化 ⑩ 联系人导出（系统通讯录或 VCF/vCard）。
- 六维度等价（黑盒验收口径）：UI 一致性、交互一致性、状态一致性、数据一致性、异常一致性、工作流一致性。
- 概率性功能（OCR、字段识别）评估：固定数据集 dataset/（46 张 PNG + ground_truth.json）做字段级召回统计，与参考应用对比并分析错误。
- 红线：
  - 100% 黑盒：不获取源码、不逆向、不复制参考应用算法/内部资源。
  - 不编造字段：名片上没有的信息（如网址）不得补写；"合理猜测"算软件错误（T09）。
  - 拒绝云端 OCR API（联网+密钥+计费与黑盒复刻红线冲突）；OCR 已终锁 Apple Vision 离线内置（ML Kit 保留为备选对照，不启用）。
  - 参考版本锁定 CamCard 8.65.0（App Store id349447615）。
- 代码质量：最高质量生产级代码，不因"作业"降级；每步规格/测试驱动，禁止一次性生成整个 App。

## 2. 已完成状态（W1–W6）

| 里程碑 | 内容 | 状态 |
|---|---|---|
| W1 规格 | docs/spec.md（主规格）、docs/reference-test-suite.md（T01–T21）、docs/黑盒观察记录.md、dataset/（46 张 + GT v3） | 完成 |
| W2 骨架 | Sources/CardCore（模型/仓库/搜索/校验/Mock）、iOS 五视图、CardReplica.xcodeproj（手写 pbxproj）、单测+UI 测试 | 完成 |
| W3 Vision | CardVisionService（VNDetectRectanglesRequest 区域检测 + CIPerspectiveCorrection 矫正 + VNRecognizeTextRequest zh-Hans/en-US OCR，禁语言校正）；ScanEntryView 相册导入真接入；CGImage 双平台输入 | 完成 |
| W4 提取+校验 | CardFieldExtractor（标签剥离→值形态分桶→语义关键词→先纠错后分类，15 条短语级词典）；ScanConfirmView/ViewModel（人工确认页，底部固定操作栏）；BusinessCard 增 department/fax；评估器双口径；OpenSpec 变更 build-field-extraction-and-confirm | 完成，CI 全绿（run 40650975446，main d0f640d） |
| W5 持久化+导出 | JSONFileCardRepository（Codable JSON 文件 + 原子写 + 损坏回退）、CardImageStore（原图/矫正图 PNG 落盘）、VCardBuilder（VCF 3.0）、AppDependencies 默认注入文件仓库、详情页导出入口 + 真实原图显示、T18 杀进程重开 UI 测试；OpenSpec 变更 build-persistence-and-export | 完成，CI 全绿（run 42157854342） |
| W6 闭环+验收 | CameraCaptureView（真机相机：权限/预览/快门/重拍）、QuadAdjustView（四角手动调整）、T21 端到端旅程（保存→编辑→标签→导出→删除）、10 张 UI 截图与对比说明、README/验证报告回填 | 完成，CI 全绿（run 42459168166，main d7b57e6） |

**关键实测数字（46 张，CI macOS，artifact evaluation-report.json）**：GT 非空字段 291；OCR 基线字段召回 257/291 = 88.32%；提取后 261/291 = 89.69%；词典纠错命中 15 次；平均行置信度 0.6375（低于 0.7 复核阈值，含低置信或纠错字段的卡片进入人工校验页，属设计内行为）；失败卡 41/46；矩形检测率 6/46 = 13.04%（C41–C46 名片置于背景、含独立边界，全部检出，C45 透视畸变、C46 边缘遮挡，透视矫正路径 CI 可验证）。详见 docs/验证报告.md §5。

**OpenSpec 变更**：build-card-holder-skeleton（W2）、build-capture-and-ocr（W3）、build-field-extraction-and-confirm（W4）、build-persistence-and-export（W5，含 specs/data-model、persistence、export）。四个变更均已实现并 CI 全绿，且已于 2026-11-30 以 `--skip-specs` 归入 `openspec/changes/archive/`；主干 `openspec/specs/` 同步补全为 10 个 capability、43 条 requirement（`validate --all --strict` → 10 passed / 0 failed，五个变更归档后 active 清零）。依据与决策见 `docs/evidence/openspec-reconciliation.md`。

## 3. 剩余待办（W1–W6 已完成）

以下两项无法在本机（Windows）或有网络的 CI 上完成，需实验室 macOS 或物理 iPhone：

- `revise-from-peer-review` 归档：已归档（2026-11-30，`--skip-specs`），active 变更清零。
- 真机验证：物理 iPhone 上的相机拍摄（权限/预览/快门/重拍）与实拍照片的矩形检测/透视矫正链路；模拟器无相机，CI 不覆盖。

已完成的验收动作：T01–T21 与 docs/UI验收清单.md 已逐项过（详见 docs/验证报告.md §3）；10 张 UI 截图已入 docs/screenshots/ 并附 docs/UI截图对比说明.md。

## 4. 工程结构与约定（必守）

```
2451316-CamCardReplica/
├── AGENTS.md            ← 本文件（衔接手册）
├── PROJECT_RULES.md     ← 工程规则（先读）
├── README.md            ← 总览 + 运行/CI 说明 + 当前状态
├── docs/                ← 规格、测试套件、验证报告、追踪表、UI 验收清单、黑盒观察记录、SDD 流程说明
├── openspec/            ← OpenSpec 主规格（11 capability）与已归档变更（changes/archive/）
├── Sources/CardCore/    ← 共享核心库：BusinessCard / CardFieldValidation / CardSearch / CardRepository / JSONFileCardRepository / CardImageStore / VCardBuilder / 各 ViewModel / CardFieldExtractor / ScanConfirmViewModel / OcrResult / ExtractedValue
├── Sources/CardVision/  ← CardVisionService（CGImage 输入，iOS/macOS 共用）+ OrientationDetector
├── Sources/CardDatasetEvaluator/ ← 评估器可执行工具（main.swift）
├── iOS/                 ← SwiftUI 视图（CardReplicaApp；Features/CardList：CardListView / CardDetailView / ManualCardView / ExportSheet；Features/Search：CardSearchView；Features/Scanner：ScanEntryView / ScanDraftView / CardConfirmView / CameraCaptureView / QuadAdjustView）
├── Tests/CardCoreTests/ ← CardCore 单元测试（swift test，186 个）
├── Tests/CardVisionTests/ ← CardVision 单元测试（swift test，11 个；合计 197）
├── UITests/             ← XCUITest（模拟器，20 个用例）
├── dataset/             ← 46 张 PNG + ground_truth.json + cards_spec.json + render_cards.py
├── scripts/             ← 本机（Windows）可复用工具脚本，见 §6
├── CardReplica.xcodeproj / Package.swift
└── .github/workflows/ci.yml
```

约定：
- **共享核心**：SwiftPM 与 Xcode App Target 编译同一份 Sources/CardCore 源文件。**新增 Swift 文件必须同时注册进 pbxproj 四处**（PBXFileReference + PBXBuildFile + Group children + SourcesBuildPhase），否则 Xcode 构建报 cannot find type in scope（SwiftPM 侧自动拾取，Xcode 侧不会）。可跑 scripts/patch_pbxproj_w4.py 参考写法或用 verify_project.py 校验。
- 业务逻辑在 ViewModel（@MainActor + ObservableObject），视图只做展示；核心值类型（BusinessCard 等）不 import SwiftUI。
- UI 测试可寻址元素必须设 accessibilityIdentifier；UI 测试注入用 launchArguments（-uiTestSeededCards / -uiTestConfirmFlow）。
- BusinessCard 字段顺序（memberwise 初始化器按声明序）：id, name, company, jobTitle, department, mobile, mobile2, phone, phone2, fax, email, email2, website, address, tags, notes, originalImageFileName, processedImageFileName, createdAt。
- 中文 UI 文案；无 emoji。

## 5. 本机环境（Windows，重要）

- **无法本地编译 SwiftUI/Vision**：本机 Windows 无 Xcode/Swift 工具链（swift/xcodebuild 均未安装），且 SwiftUI/Vision/PhotosUI 仅 Apple SDK，因此含这些框架的 iOS App 与 CardVision（依赖 Vision 框架）都无法本地构建。编译/测试/OCR 实测的**日常替代验证**走 GitHub Actions macOS runner（macos-15 + Xcode 16）；T01–T21 与 UI 测试、相机拍摄均已实现，CI 覆盖构建/单测/46 卡数据集/模拟器 UI 测试，**相机权限弹窗与实拍检测链路未在真机验证**。
- **推送不用 `git push`**：项目仓库为私有仓库，本机 git 配置了 `credential.helper=manager`，在非交互 Shell 里 `git push` 会卡在凭据管理器等输入（并非网络被墙；github.com 与 api.github.com 当前均可连通）。推送一律用 `scripts/push_via_api.py`：读取本地 git 状态（HEAD/ls-files/log/config）后，经 `api.github.com` 的 REST Git Data API（blob→tree→commit→ref，自动处理空仓 seed 与 422 回退）重建提交并更新 ref。
- **token**：GitHub Personal Access Token 由用户提供，只经环境变量 `$env:GH_TOKEN` 传入，**绝不写入任何文件、git 配置或提交内容**。
- 本地只能做不依赖编译器的静态校验：scripts/verify_project.py（括号配平、pbxproj 引用一致性、YAML、数据集计数）。
- Shell 是 PowerShell 7；git、node、npm、python、curl.exe、where.exe 均在 PATH（git 解析到 `C:\Program Files\Git\cmd\git.exe`，node/npm 在 `C:\Program Files\nodejs`）。本机无独立 Bash 环境（仅 `C:\WINDOWS\system32\bash.exe` 的 WSL 启动器，脚本未依赖它）。

## 6. 命令手册

```powershell
# 本机静态校验（每次改动后必跑，期望 ALL CHECKS PASSED）
python scripts/verify_project.py

# 推送（先设 token，再跑；成功末尾输出 "verify branch: main <sha>"）
$env:GH_TOKEN='<用户提供的 token>'
python scripts/push_via_api.py

# 查 CI 状态（run id 在推送后出现在仓库 Actions 页或 API）
# 用 API：https://api.github.com/repos/wenjialu727/2451316-CamCardReplica/actions/runs?per_page=3
# 日志：runs/{id}/jobs → jobs/{jobId}/logs（Invoke-WebRequest -OutFile 下载后查看 error: / Test Case failed）

# macOS（实验室或 CI runner 内）
swift build
swift test
swift run CardDatasetEvaluator --dataset dataset/cards --ground-truth dataset/ground_truth.json --output evaluation-report.json
xcodebuild -project CardReplica.xcodeproj -scheme CardReplica -destination 'generic/platform=iOS Simulator' -configuration Debug build CODE_SIGNING_ALLOWED=NO
# UI 测试：xcodebuild ... -destination "platform=iOS Simulator,id=<UDID>" test CODE_SIGNING_ALLOWED=NO

# OpenSpec（macOS/CI；本机有 Node/npm，Windows 兼容性待确认，最终以 CI/实验室为准）
npm install
npm run spec:init
npx --no-install openspec validate --all --strict
```

CI 六阶段：swift build → swift test → CardDatasetEvaluator（46 张，artifact vision-evaluation）→ xcodebuild build → 模拟器 UI 测试（含 T21）→ 导出并上传 UI 截图（artifact ui-screenshots）。

## 7. 常见坑（W4 修复历程沉淀，W5 大概率复用）

1. **pbxproj 漏注册**：SwiftPM 自动拾取新文件，Xcode 单 target 不会；报 "cannot find type 'X' in scope"。改 pbxproj 四处后跑 verify_project.py。
2. **纠错须先于分类**：词典纠错在分类之后做，形近字行（技术总脂→技术总监）无法被 isJobTitle 识别。W4 已改为整行预纠错再分类，来源行保留原文。
3. **CGImage 占位图**：`CGBitmapInfo.premultipliedLast` 不存在（premultipliedLast 是 CGImageAlphaInfo 成员）；需 `CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)`。
4. **Form 懒加载**：SwiftUI Form/List 屏外 Section 不实例化，accessibility 树里不存在 → UI 测试找不到按钮。固定操作栏用 `.safeAreaInset(edge: .bottom)` 而非 Form 末尾 Section。
5. **navigationDestination 双 push**：push 后的 onAppear 里立刻再 push 会被动画吞掉；注入延迟约 300ms 再触发。
6. **XCTAssert 闭包内不能 await**：先 `let` 取结果再断言。
7. **upload-artifact 拒绝 `..` 相对路径**：xcresult 上传改为先 find 绝对路径写入 GITHUB_OUTPUT，再引用 steps 输出。
8. **Swift memberwise 初始化器按声明序传参**：改 BusinessCard 字段顺序后同步所有调用点。
9. **token 失效/更换**：用户可能中途换 PAT；统一经 $env:GH_TOKEN 传，脚本从环境变量读。
10. **API 查询偶发空 stdout**：PowerShell 下把结果 Out-File 再 Read，不要依赖管道直接回显。

## 8. 工作流纪律（每个任务闭环）

1. 先读本文件 + PROJECT_RULES.md + 相关 docs/openspec specs。
2. 小步走：OpenSpec 变更提案 → 设计/任务 → 实现（模型→单测→视图→UI 测试）→ 本地静态校验 → 推送触发 CI → 等全绿 → 回填 docs/验证报告.md 与 README 状态。
3. 每完成一项修补后暂停向用户确认（用户偏好）。
4. 不提交本机无法验证的"已通过"结论；CLI/真机项留"待验证"并写清原因。
5. 文档更新：docs/验证报告.md（验证记录）、README.md（当前状态）、笔记（人工维护，不归 Codex 管）。
6. 代码提交信息遵循 conventional commits（feat/fix/docs/wip 前缀）。
