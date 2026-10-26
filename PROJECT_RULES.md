# 项目规则

1. 本工程是 CamCard「名片数字化与联系人管理」功能切片的 100% 黑盒复刻；只观察外部行为，不获取源码、不逆向、不复制其算法与内部资源。
2. 先读 docs/spec.md、docs/reference-test-suite.md 和当前 openspec/specs，再生成变更提案、Delta、设计和任务。
3. 确定性功能（UI、导航、状态、持久化、编辑、删除、搜索、标签、导出）必须 100% 通过参考测试套件；概率性功能（OCR、字段识别）用固定数据集 + Ground Truth 做字段级准确率评估。
4. AI 不得编造名片上不存在的字段（如无网址不得补网址）；"合理猜测"在信息抽取中是软件错误。
5. 禁止一次性提示生成整个 App；按 SDD 拆分独立可测单元，每步以规格与测试驱动。
6. 新建 Model / ViewModel / View：核心值类型独立于 SwiftUI（Sources/CardCore），业务逻辑不得写进 View；ViewModel 使用 @MainActor + ObservableObject。
7. 统一核心源文件：Xcode App Target 与 Package.swift 编译同一份 Sources/CardCore，不维护两份引擎。
8. 参考环境与参考版本以 docs/spec.md 为准；无 iPhone 时按 docs/黑盒观察记录.md 的替代观察方案，并在文档中标注待确认项。
9. 按任务和场景验证；真实运行的测试与构建才能勾选，CLI 与 UI 验证受阻必须留待验证，不提前归档。
10. 所有 AI 生成代码必须经过测试与人工验证才能纳入最终产物；验证结果记录在 docs/验证报告.md。
