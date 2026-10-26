# 2451316-CamCardReplica

100% 黑盒复刻 CamCard（名片全能王）「名片数字化与联系人管理」功能切片 —— SDD + TRAE 规格驱动开发（移动应用开发课程作业1）。

## 作业与交付说明

- 课程：移动应用开发 42040101（同济大学 2026-2027 第 1 学期）
- 作业：Homework1 — 100% Black-Box Replication of a CamCard Feature Slice Using SDD + TRAE
- 截止：2026/11/8 23:59
- 提交：Canvas 一份上传文件（按 2451316-xxx 命名，本目录即最终打包根目录）

## 目录结构

| 路径 | 内容 |
|---|---|
| `docs/spec.md` | 项目主规格：黑盒定义、参考环境、10 个功能点行为契约、数据模型、评估标准 |
| `docs/reference-test-suite.md` | 参考测试套件 T01–T20（Given/When/Then 可执行化） |
| `docs/黑盒观察记录.md` | CamCard 黑盒观察记录与无 iPhone 替代观察方案 |
| `docs/规格测试追踪表.md` | 规格 → 测试 → 实现追踪 |
| `docs/UI验收清单.md` | 人工 UI 验收清单 |
| `docs/验证报告.md` | 真实构建/测试/CLI 验证记录（分项、留待验证项） |
| `docs/SDD流程说明.md` | OpenSpec 提案→应用→归档工作流与 TRAE 用法 |
| `openspec/` | OpenSpec 主规格与活动变更（`build-card-holder-skeleton`） |
| `Sources/CardCore/` | 独立核心库：模型、仓库、搜索、校验、Mock（App 与 swift test 共用同一份源文件） |
| `Tests/CardCoreTests/` | 核心单元测试（`swift test` 入口，Package.swift） |
| `iOS/` | SwiftUI App Target：MVVM 视图与视图模型 |
| `UITests/` | Xcode UI 测试（模拟器执行） |
| `dataset/` | 40 张虚构名片数据集 + Ground Truth + 渲染脚本（v2，W3 扩充） |

## 立即运行（实验室 macOS）

```bash
# 1. 核心单元测试（完整 Xcode）
cd 2451316-CamCardReplica
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test

# 2. 打开 App（Xcode 打开 CardReplica.xcodeproj，选择 CardReplica scheme，模拟器运行）
open CardReplica.xcodeproj

# 3. 模拟器 UI 测试：Xcode 中选中 CardReplicaUITests，Command-U

# 4. 40 张数据集 Vision 实测（无 Xcode 也可，纯 SwiftPM）
swift run CardDatasetEvaluator --dataset dataset/cards --ground-truth dataset/ground_truth.json --output evaluation-report.json
```

## CI（GitHub Actions，无需实验室 Mac 也能全量验证）

推送 `main`/`master` 后自动触发 `.github/workflows/ci.yml`（macos-15 runner，Xcode 16）：

1. `swift build`：CardCore + CardVision + CardDatasetEvaluator 编译通过
2. `swift test`：CardCore 全部单元测试
3. `swift run CardDatasetEvaluator`：40 张数据集 Vision 字段级召回/检测率/平均置信度统计，报告上传为 artifact（`vision-evaluation`）
4. `xcodebuild build` + 模拟器 UI 测试（T01/T02/T12/T13/T17，CODE_SIGNING_ALLOWED=NO）

流水线设计意图：CardVisionService 为 CGImage 输入（Foundation/CoreImage/CoreGraphics/Vision），iOS 与 macOS 共用同一份管线代码，因此 CI 在 macOS 上即可完成本机（Windows）无法做的编译、测试与 OCR 实测。相机真机拍摄仍无法在模拟器覆盖，属真机待测项（实验室 iPhone 或借用设备）。

## OpenSpec 环境

```bash
npm install
npm run spec:init        # openspec init --tools trae --profile core
npx --no-install openspec validate --all --strict
```

OpenSpec 固定为 1.13.2，与课程案例一致。

## 当前状态（2026-10-26）

- 已完成：W1 规格层（spec.md、测试套件、数据集与 Ground Truth v2 共 40 张）+ W2 工程骨架（CardCore、名片夹首页、详情页、扫描入口、单测与 UI 测试）+ W3 规格增量与 Vision 管线（区域检测/矫正/OCR，CGImage 双平台版）+ GitHub Actions CI 全绿（run 40288643679：swift build、swift test、40 张数据集 Vision 实测、模拟器 UI 测试 T01/T02/T12/T13/T17 全部通过）。
- 40 张实测结论：总体字段召回 89.6%（356/397），平均行置信度 0.647，Vision 终锁为 OCR 主引擎（ML Kit 备选）；合成全幅数据集矩形检测率 0%（卡片铺满画面无边界可检），透视矫正路径待真机实拍照片触发。评估报告见 evaluation-report.json（本地）与 CI artifact vision-evaluation。
- 待办：相机真机拍摄验证（真机待测项）、OpenSpec CLI 严格校验（实验室/CI 补充）、W4 字段提取与人工校验、W5 持久化与导出、W6 100% 验收与回归。
- 参考版本已锁定：CamCard 8.65.0（官方 App Store id349447615）；真机观察只做差异修订，见 `docs/黑盒观察记录.md`。

## 依据的课程材料

- 作业要求：Homework1/Mobile Application Development Course Assignment-v2.docx
- SDD Demo：OpenSpec_TRAE_HelloWorld_to_iOS_Calculator_Complete_Case（老师完整案例，本工程结构对齐该案例）
- MVVM 课程材料：SwiftUI_MVVM_Observation（@MainActor + ObservableObject + @Published 模式）
