# Design

## 口径对齐原则
本变更只让主干规格反映当前实现，不改变实现。`card-holder` 主干在 R9 归档时忠实保留了 v2 各 delta 累积的历史措辞，其中 `Scan entry`（R1 占位）与 `Search entry placeholder`（R7 占位）已被后续真实实现取代，属于冗余过期条目。

## Scan entry 改写
原 requirement 写的是「扫描占位页 + R1 占位文案」。当前 `ScanEntryView` 实际提供相机拍摄（`captureButton`）与相册导入（`importButton`）两条入口，并可返回名片夹。改写为与实现一致的契约，`Enter scanner` 场景保留 T02 行为，新增 `Cancel returns without residual state` 对应当前已有的 UI 用例 `testCancelAfterCaptureLeavesNoResidualState`（T20a），不引入新测试。

## Search entry placeholder 移除
v2 的 `Search` requirement（3 个场景：Search by company / Empty query / Tag chip filters results）已是真实搜索页契约。`Search entry placeholder` requirement 与之重复且描述过期。优先以 `## REMOVED Requirements` 声明移除；若 OpenSpec CLI 1.13.2 不支持 REMOVED 段落（以 `validate --strict` 实际报错为准），则改用 MODIFIED 把该 requirement 改写成「搜索入口进入真实搜索页」并删除占位场景，确保主干不再出现「搜索占位页」「查询逻辑在 R7 实现」。`Search` requirement 本身不动。
