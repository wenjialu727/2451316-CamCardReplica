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

## 3. 增量规划（映射六周节奏）

| 增量变更 | 周次 | 状态 |
|---|---|---|
| build-card-holder-skeleton | W1–W2 | 已完成（数据模型、仓库、名片夹首页、详情页、扫描入口、单测与 UI 测试；已归档） |
| build-capture-and-ocr | W3 | 已完成（相机入口/相册导入、区域检测、透视矫正、OCR 中间态；已归档） |
| build-field-extraction-and-confirm | W4 | 已完成（结构化提取、词典纠错、人工确认闭环；已归档） |
| build-persistence-and-export | W5 | 已完成（JSON 文件持久化、图片落盘、VCF 导出、T18/T19；已归档） |
| final-acceptance | W6 | T01–T21 全通过（含 T21 端到端旅程）、误差分析、回归、10 张截图；openspec archive 与严格校验已于 2026-11-30 在本机完成（10 capability / 43 requirement，10 passed / 0 failed；批次 12.1 归档四个历史变更时为 11 passed，批次 13 归档 revise 后为 10） |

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
