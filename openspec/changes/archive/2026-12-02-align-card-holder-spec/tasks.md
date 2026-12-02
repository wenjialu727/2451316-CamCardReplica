# Tasks

## 1. card-holder delta
- [x] 1.1 `align-card-holder-spec` 变更四件套（proposal / tasks / design / .openspec.yaml）
- [x] 1.2 MODIFIED `Scan entry`：扫描入口页（相机 + 相册），保留 T02 场景，新增取消不残留场景
- [x] 1.3 REMOVED `Search entry placeholder`（若 CLI 不支持 REMOVED 则改 MODIFIED 兜底）

## 2. 归档与校验
- [x] 2.1 `npx --no-install openspec validate align-card-holder-spec --strict` 通过
- [x] 2.2 归档后 `card-holder` 主干无「占位 / R1 阶段 / R7 实现」措辞
- [x] 2.3 `npx --no-install openspec validate --all --strict` 仍为 11 passed

## 3. 文档对齐
- [x] 3.1 `docs/reference-test-suite.md` 旧用例名换成 v2 现行 20 条
- [x] 3.2 文首补说明 + 单测计数 186 + 11
