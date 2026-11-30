# 复刻规格（spec.md）

> 项目：2451316-CamCardReplica —— CamCard「名片数字化与联系人管理」功能切片 100% 黑盒复刻
> 依据：Homework1/Mobile Application Development Course Assignment-v2.docx（课程作业要求）
> 版本：v0.1（2026-10-26，W1 规格基线；随各周变更以 OpenSpec Delta 演进）

## 1. 任务与目标

在六周内，使用规格驱动开发（SDD）+ TRAE，对 CamCard（名片全能王）的**名片数字化与联系人管理**功能切片做 100% 黑盒复刻。复刻的是**可观察行为**，不是内部实现：

- 不获取 CamCard 源码、不逆向、不复制其 AI 模型 / OCR 算法 / 服务端系统；
- 「100%」= 在教师锁定的功能范围、参考版本、设备环境与测试用例下，可观察行为六维度完全等价：UI 一致性、交互一致性、状态一致性、数据一致性、异常一致性、工作流一致性。

本作业**不是**「调用 OCR 服务识别一段文字」的演示原型；必须形成 产品行为 → 规格 → 架构 → 实现 → 测试 → 差异分析 → 修订 → 回归 的完整工程闭环。

## 2. 参考环境（标准化参考环境）

| 项 | 锁定值 | 状态 |
|---|---|---|
| 参考应用 | CamCard（名片全能王，App Store 中国大陆区 id349447615，合合信息官方） | 版本 8.65.0（2026-10-19 更新）已锁定；真机观察后只做差异修订（见 2.1） |
| 复刻目标平台 | iOS（SwiftUI），最低 iOS 17，Swift 6 | 已锁定（课程材料与作业要求一致） |
| 开发环境 | Xcode + iOS Simulator（实验室 macOS） | 已锁定 |
| 应用语言 | 中文为主，界面文案中文 | 已锁定 |
| 登录状态 | 不登录、仅免费功能 | 已锁定 |
| 名片测试数据集 | 本工程 dataset/ 46 张虚构名片 + Ground Truth | v3 已建（W5 扩充检测样本至 46） |
| 参考测试套件 | docs/reference-test-suite.md T01–T21 | v2 已建（W1 建 T01–T20，W6 增 T21 端到端旅程） |

### 2.1 参考版本锁定（无 iPhone 的替代观察方案）

当前无 iPhone 真机，黑盒观察采用替代方案，已锁定的值如下：

- 参考版本：**CamCard（名片全能王）iOS 8.65.0**（App Store 中国大陆区 id349447615，合合信息官方，2026-10-19 更新）。注意排除同名山寨应用（id1498739833，开发商 Dream Downloader Infotech Ltd，版本 1.1.1），参考版本一律以合合信息官方链接为准。
- 行为基线：以课程提供的 `CamScanner Intro-EN.docx`、`iOS版扫描全能王APP功能介绍与分析.docx`（老师 9/20 发布）为主，App Store 官方功能页描述为辅；8.65.0 的具体 UI 细节已按课程材料与公开资料核对。
- 条件允许时安装 CamCard 安卓版做行为对照（安卓版与 iOS 版功能边界差异需记录）；
- 真机观察用于差异修订；若发现与 8.65.0 公开行为不一致，只做差异修订并记录于 `docs/黑盒观察记录.md`。

> 已锁定：CamCard 参考版本 8.65.0、iOS 参考版本 17+（复刻目标）、设备规格待实验室确认。任何不依赖设备规格的行为规格已先行冻结，锁定后只做差异修订。

## 3. 完整工作流（端到端功能切片）

```
名片夹首页 → 扫描入口 → 拍摄/相册导入 → 名片区域检测 → 透视/方向矫正
→ OCR 文本识别 → 结构化字段提取 → 人工校验修正 → 保存名片
→ 名片夹（搜索/标签/详情/编辑/删除）→ 联系人导出
```

该工作流必须真实端到端可用；「拍照 → OCR → 显示一段文本」不算完成。

## 4. 数据模型（BusinessCard）

### 4.1 Schema（确定性契约）

```
BusinessCard
├── id: UUID
├── originalImage: 文件名引用（String?，W3 起写入）
├── processedImage: 文件名引用（String?，W3 起写入）
├── name: String
├── company: String
├── jobTitle: String
├── department: String（W4 起）
├── mobile: String
├── phone: String
├── fax: String（W4 起）
├── email: String
├── email2: String（W5 起，第二邮箱）
├── website: String
├── address: String
├── tags: Set<String>
├── notes: String
└── createdAt: Date
```

已纳入（W4）：department、fax；仍预留：postalCode。

### 4.2 字段规则

- 所有字段允许为空（名片可以缺字段，T09）；
- 保存时不得自动填充空字段，不得编造不存在的信息；
- 同一名片可含多个手机号/邮箱（mobile/phone/fax 分离承载电话；email/email2 承载两个邮箱）；
- 搜索索引字段：name、company、jobTitle、department、mobile、phone、fax、email、email2（大小写不敏感、去首尾空白）。

## 5. 功能规格（10 个功能点）

> 行为契约采用 SHALL 句式；每条对应 docs/reference-test-suite.md 中的场景。确定性功能与概率性功能的分级见第 6 节。

### 5.1 Feature 1：名片夹首页（Card Holder Home）

- SHALL 展示名片列表；无名片时 SHALL 显示空态；
- SHALL 提供扫描入口与搜索入口；
- 每张名片 SHALL 显示摘要（姓名、公司、职位）；
- 点击条目 SHALL 进入详情页；
- 添加名片后 SHALL 立即出现在列表；删除后 SHALL 立即消失。

### 5.2 Feature 2：拍摄与导入（Capture & Import）

- SHALL 支持相机预览、权限请求、拍摄按钮、返回/取消、重拍、相册导入、拍摄后预览、确认进入识别；
- 异常路径：相机权限拒绝、相册权限拒绝、流程中途退出，均 SHALL 按规格处理（提示 + 可恢复）。

### 5.3 Feature 3：区域检测与图像矫正（Detection & Correction）

- SHALL 自动检测名片区域并可视化边界；
- SHALL 自动裁剪、透视矫正、方向矫正；
- SHALL 提供手动调整、确认与重拍；
- 覆盖测试数据：正面、透视畸变、轻微旋转、深/浅背景、阴影、卡片边缘遮挡、复杂桌面背景。

### 5.4 Feature 4：OCR 文本识别（概率性）

- SHALL 从名片图像识别文本，保留**原始 OCR 输出**（中间态，供误差分析）；
- 覆盖：中文、英文、中英双语、横版、竖版、不同字体字号、复杂版式、多电话、缺字段、复杂背景与 Logo；
- 不要求与 CamCard 逐字一致，但必须满足测试数据集行为要求并做字段级准确率统计。

### 5.5 Feature 5：结构化字段提取（概率性）

- SHALL 将 OCR 文本解析为字段：name、company、jobTitle、mobile、phone、email、website、address（可选：department、fax、email2、postalCode、notes）；
- 必须暴露三种中间态：原始 OCR → 结构化字段 → 人工修正 → 最终联系人；
- 无法可靠确定的字段 SHALL 返回空（nil/空串），**不得推断或编造**（T09）；
- 覆盖歧义：字段歧义（Apple 是公司/产品/地址）、姓名与公司混淆、多电话（手机/办公/传真）、中英混排、缺字段。

### 5.6 Feature 6：识别确认与人工修正（Human-in-the-Loop）

- AI 识别结果 SHALL 经过用户校验后才能保存；用户 SHALL 可修改 name、company、jobTitle、mobile、phone、email、email2、website、address；
- 必须正确处理：空字段、多电话、多邮箱、错误字段、OCR 拼写错误、用户修改、取消修改。

### 5.7 Feature 7：保存与详情页

- 确认后 SHALL 创建结构化 BusinessCard 记录并落入仓库；
- 详情页 SHALL 支持：查看原始名片图、查看识别字段、编辑、保存、删除、返回；
- 点击电话/邮箱/网址 SHALL 调用系统对应能力（电话拨打、邮件、浏览器）。

### 5.8 Feature 8：搜索与基础管理

- SHALL 支持按姓名、公司、职位、电话、邮箱搜索；
- SHALL 支持标签生命周期：创建标签 → 给名片打标签 → 按标签查看 → 删除标签；
- SHALL 支持给名片添加简单备注。

### 5.9 Feature 9：本地持久化

- SHALL 实现真实本地持久化；关键验收：扫描 → 识别 → 修正 → 保存 → 杀进程 → 重开 → 名片仍在且可打开；
- 原图、修正字段、标签、备注均 SHALL 在重启后保留；数据丢失视为功能未完成。

### 5.10 Feature 10：联系人导出

- SHALL 至少实现其一：存入系统通讯录 或 导出 VCF/vCard；
- 字段映射 SHALL 覆盖：姓名、公司、职位、电话、邮箱、地址；
- 不做 CamCard CRM 云同步。

## 6. 确定性 vs 概率性（评估标准）

| 类别 | 范围 | 验收 |
|---|---|---|
| 确定性功能 | UI、导航、状态迁移、数据持久化、编辑、删除、搜索、标签、导出 | 参考测试套件 T01–T21 中对应场景 **100% 通过** |
| 概率性功能 | OCR、姓名/公司/职位/电话/邮箱/地址识别 | 固定数据集 + Ground Truth 字段级准确率统计，与参考应用对比，分析错误成因，允许人工修正 |

概率性功能必须保留原始 AI/OCR 输出与结构化结果，作为误差分析证据（dataset/ 与 docs/验证报告.md）。

## 7. 明确排除范围（非目标）

用户注册、会员/订阅/支付、广告、云账号同步、多设备同步、团队共享名片库、Salesforce/CRM 同步、企业权限与组织架构、数字名片设计/模板/二维码交换、邮件签名、虚拟背景、AI 商业智能/公司分析/财务分析/推荐、会议录制/纪要、客户销售管道。扩展功能不得替代任何必需核心功能。

## 8. 开发方法与 SDD 流程

- 工程结构对齐课程案例（OpenSpec_TRAE_HelloWorld_to_iOS_Calculator_Complete_Case）：openspec 主规格 = 现行契约，变更 = 增量契约，归档 = 合并主规格；
- 六周节奏：W1 规格+数据集+测试套件；W2 架构+UI+数据模型+单测；W3 相机+OCR；W4 字段提取+人工校验；W5 管理+持久化+导出；W6 100% 验收+回归+误差分析+文档；
- 每个功能增量走 `/opsx-propose → 审查 → /opsx-apply → 验证 → /opsx-archive`，验证证据写入 docs/验证报告.md；
- 禁止一次性提示生成整个 App；AI 代码必须通过测试与人工验证才能纳入。

## 9. 待确认 / 风险清单

| 项 | 影响 | 对策 |
|---|---|---|
| CamCard 参考版本 | 行为细节可能漂移 | 已锁定 8.65.0（官方 App Store id349447615）；真机观察后只做差异修订（2.1） |
| OCR 引擎选择 | 准确率差异 | 已终锁：主选 iOS Vision（内置离线、无第三方依赖，VNDetectRectanglesRequest+VNRecognizeTextRequest 同框架闭环）；ML Kit 作备选对照保留。经 CI（macOS）46 张数据集字段级实测：OCR 基线召回 88.66%（258/291），提取后 90.38%（263/291，明细见 docs/验证报告.md §5，run 46366767427）后锁定；矩形检测率 6/46（C41–C46 名片置于背景全部检出，透视矫正路径已可验证） |
| Vision 中文语言校正限制 | 中文不支持 language correction/customWords（Apple 文档明确） | 人名/公司名等专有名词纠错放在 W4 字段提取层做规则/词典兜底，不依赖 OCR 引擎 |
| 数据集规模 46 张（作业建议 30–50） | 覆盖面 | v3 已扩充至 46 张（新增旋转/低照度/英文竖版/双语竖版/最简缺字段，以及 6 张置于背景的检测样本，含透视畸变与边缘遮挡） |
| 实验室 Mac 上构建验证 | 本机（Windows）无法编译 SwiftUI | 已由 GitHub Actions（macos-15/Xcode 16）作日常替代验证完成：swift build、swift test、46 张数据集实测、模拟器 UI 测试与截图导出全绿（末轮 run 46366767427，2026-11-30）；相机拍摄已实现，**未在物理 iPhone 验证**（模拟器无相机） |
