# Design

## 判据
只使用 OCR 信号：对 0°/90°/180°/270° 四个候选分别旋转后识别，取每份结果「前 3 行平均置信度」作为分数。最高分必须比 0° 至少高 `0.10` 才采用，否则保留 0°。这满足用户 12/2 拍板的两类允许判据中的 B 类（四候选取最高行置信度），并显式禁用图像几何宽高比与 fieldHits 计数。

## 模块边界
`TextRecognizing` 是 iOS target 的 `@MainActor async` 协议，而检测器要求同步、Sendable。因此检测器在 CardVision 内定义同步的 `OrientationRecognizing`，`CardVisionService` 已原生满足该签名（`recognizeText(in:) throws -> OcrResult`），无需新识别器。旋转复用 `CardVisionService.rotate(_:quarterTurns:)`，沿用既有 CG 绘制路径。

## 接线与降级
`ScanDraftView` 在矫正后、OCR 前调用检测器；非 0 且为 90 的整数倍时才真正旋转，旋转失败或检测抛错都回退 0°，不中断扫描。角度随 `CardConfirmView` 的 `autoRotatedDegrees` 传入，仅 `degrees % 360 != 0` 时渲染 `autoRotatedMarker`，杜绝硬编码标记。

## 评估隔离
46 卡评估器直接调用 `CardVisionService`，不经过 `ScanDraftView` / `OrientationDetector`，因此本批不改变评估路径与指标。

## UI 测试确定性
Vision stub 场景（`-uiTestDetectedQuad` / `-uiTestDetectionMiss`）注入 0° stub，避免真实 OCR 在合成图上误判；`-uiTestOrientationRotated` 注入 90° stub，专门验证标记展示。
