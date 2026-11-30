# Design: Build Persistence & Export

## Decisions

### D1: JSON 文件 + actor 仓库（对齐 ADR-0001）
- 新增 `JSONFileCardRepository`，遵循现有 `CardRepository` 协议，内部维护 `[UUID: BusinessCard]` + 插入序，启动时从 `cards.json` 解码加载，`save`/`delete` 后立即写回。
- 放弃 Core Data / SwiftData：数据量小、`BusinessCard` 已是 Codable、CI 单测成本低。

### D2: 存储位置
- 根目录 `Application Support/CardReplica/`：`cards.json` + `images/`。文件名用 `UUID().uuidString + ".png"`，由 `BusinessCard.originalImageFileName / processedImageFileName` 引用。

### D3: 原子写与损坏恢复
- `JSONEncoder` → `Data.write(to:options:.atomic)`；解码失败回退空库并保留错误信息，不崩溃。

### D4: 图片落盘职责
- `CardImageStore`（CardCore，Foundation + CoreGraphics + ImageIO）提供 `save(_ image: CGImage, name: String)` 与 `url(for:)`；扫描流程在保存前把原图/矫正图写盘并回填文件名。
- 删除名片时同步删除其引用的图片文件，避免孤儿文件。

### D5: VCF 3.0 手写导出（对齐 ADR-0002）
- `VCardBuilder` 生成 VCF 3.0：FN/N、ORG、TITLE、TEL;TYPE=CELL/WORK/FAX、EMAIL、ADR；对逗号/分号/换行/反斜杠按 vCard 3.0 转义（`\,` `\;` `\n` `\\`）。
- 放弃系统通讯录（权限弹窗 + 污染真实通讯录）；`CNContactVCardSerialization` 留作后续对照。

### D6: 导出入口
- 详情页工具栏加「导出」按钮，经 `fileExporter` 将 `VCardBuilder.vCard` 输出为 `.vcf` 写入用户选择的「文件」位置。

### D7: 注入点切换
- `AppDependencies.repository`：默认 `JSONFileCardRepository`（真实文件）；带 `-uiTestSeededCards` 时仍用 `InMemoryCardRepository(seed:)`，UI 测试确定性不受影响。新增 `-uiTestPersistentStore` 让持久化 UI 测试指向临时目录。

### D8: 测试策略
- 单测：JSON 往返、原子写、损坏回退、图片落盘、VCF 字段映射与转义。
- UI 测试：T18 用真实文件目录 `save → terminate → relaunch` 断言卡片仍在；T19 导出入口存在性检查 + M17 人工验证文件内容。

## State Transitions

- 启动：`AppDependencies` 创建文件仓库 → 解码 `cards.json` → `CardHolderViewModel.loadCards` 展示。
- 保存：确认页 → 图片写盘（回填文件名）→ `repository.save` → 写 `cards.json` → 返回名片夹。
- 删除：详情页删除 → `repository.delete` → 写 `cards.json` → 删除引用图片 → 返回名片夹。
- 导出：详情页 → `VCardBuilder` 生成文本 → `fileExporter` 落盘 `.vcf`。
