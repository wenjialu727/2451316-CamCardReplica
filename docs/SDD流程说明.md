# SDD 流程说明（OpenSpec + TRAE）

> 对齐课程案例 `OpenSpec_TRAE_HelloWorld_to_iOS_Calculator_Complete_Case` 的完整流程。

## 1. 工作流

```
/opsx-propose <change-name>   # 1. 提案：Why / What / Capabilities / Impact / Out of Scope
       ↓ 审查 proposal + specs Delta + design + tasks
/opsx-apply <change-name>     # 2. 应用：按 tasks 实现，补 Xcode 引用，跑测试与构建
       ↓ 真实测试/构建/CLI 验证（受阻项保持未勾选）
/opsx-archive <change-name>   # 3. 归档：Delta 合并进主规格，活动变更移入 archive/
```

TRAE 聊天命令使用连字符（`/opsx-propose` 等）；CLI 命令写在终端（`npx --no-install openspec ...`）。所用 TRAE 版本未展示菜单时，用自然语言提示词要求读取同一批项目文件并执行流程。

## 2. 本工程约定

- 主规格（openspec/specs/）只描述**现行已实现**的行为；待交付能力用活动变更的 ADDED/MODIFIED Delta 定义；
- 新能力用 ADDED，且以 `## Purpose` 开头；既有行为修改用 MODIFIED 并携带完整场景；
- 任务可观察、可勾选：真实运行的测试与构建才能勾选；CLI/UI 验证受阻留待验证，不提前归档；
- 禁止用改测试预期掩盖问题；禁止为本次需求擅自加未要求的范围。

## 3. 后续增量规划（映射六周节奏）

| 增量变更 | 周次 | 内容 |
|---|---|---|
| build-card-holder-skeleton | W1–W2 | 数据模型、仓库、名片夹首页、详情页、扫描入口、单测与 UI 测试（本轮交付） |
| build-capture-and-detection | W3 | 相机/相册、区域检测、矫正 |
| build-ocr | W3 | OCR 与中间态保存 |
| build-field-extraction | W4 | 结构化提取（含不编造字段红线） |
| build-verification | W4 | 人工校验与保存闭环 |
| build-persistence-and-export | W5 | 本地持久化、VCF/通讯录导出 |
| final-acceptance | W6 | T01–T20 全通过、误差分析、回归、归档 |

## 4. 常用命令

```bash
npm install
npm run spec:init
npx --no-install openspec status --change <name> --json
npx --no-install openspec validate <name> --strict
npx --no-install openspec validate --all --strict
npx --no-install openspec archive <name>
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

## 5. 参考

- OpenSpec 官方：commands.md / cli.md / writing-specs.md / supported-tools.md（Fission-AI/OpenSpec）
- 课程案例 docs/：完整案例教程.md、TRAE提示词.md、规格测试追踪表.md、UI验收清单.md、验证报告.md
