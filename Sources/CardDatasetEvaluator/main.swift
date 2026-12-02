import CardCore
import CardVision
import Foundation
import ImageIO

// MARK: - Ground Truth decoding

private struct GroundTruthFile: Decodable {
    let dataset_version: String
    let count: Int
    let cards: [GroundTruthCard]
}

private struct GroundTruthCard: Decodable {
    let id: String
    let category: String
    let layout: String
    let ground_truth: [String: String]
}

// MARK: - Evaluation model

/// One card's evaluation result, serialized into the report for error analysis.
/// `fields` is the OCR-only substring baseline; `extractionFields` is the same
/// per-field match after the W4 structured extractor (dictionary corrections
/// and rule classification applied).
private struct CardEvaluation: Codable {
    let id: String
    let detected: Bool
    let lineCount: Int
    let averageConfidence: Double
    let recognizedText: String
    let fields: [FieldMatch]
    let extractionFields: [FieldMatch]
    let extractionCard: [String: String]
    let needsReviewCount: Int
    /// Quarter turns chosen by the automatic orientation vote (0 = upright).
    let appliedQuarterTurns: Int
    /// Measured per-direction average confidences (0°,90°,180°,270°); the fast
    /// path records only the 0° value.
    let orientationConfidences: [Double]
    /// Measured per-direction horizontal-line ratios (same ordering rules).
    let orientationHorizontalRatios: [Double]
    /// Per-direction non-whitespace character counts (diagnostic evidence).
    let orientationCharacterCounts: [Int]
    /// Per-direction structural field-type hits 0...5 (diagnostic evidence).
    let orientationFieldMatchCounts: [Int]
    /// Per-direction short text preview (diagnostic evidence).
    let orientationTextPreviews: [String]
}

private struct FieldMatch: Codable {
    let field: String
    let expected: String
    let matched: Bool
}

private struct ExtractionStat: Codable {
    let fieldRecall: [String: FieldStat]
    let overallFieldRecall: Double
    let overallExpected: Int
    let overallHit: Int
    let correctionCount: Int
    let cardsFlaggedForReview: Int
}

private struct Summary: Codable {
    let tool: String
    let engine: String
    let engineParams: [String: String]
    let datasetVersion: String
    let totalCards: Int
    let detectedCount: Int
    let detectionRate: Double
    let averageLineConfidence: Double
    let fieldRecall: [String: FieldStat]
    let overallFieldRecall: Double
    let extraction: ExtractionStat
}

private struct FieldStat: Codable {
    let expected: Int
    let hit: Int
    let recall: Double
}

private struct Report: Codable {
    let date: String
    let summary: Summary
    /// Fields written by the extractor whose text cannot be found in their
    /// source OCR line and were not dictionary-corrected. Must be 0 (T09).
    let fabricated: Int
    let fabricatedCards: [FabricatedCard]
    let failures: [CardEvaluation]
    let perCard: [CardEvaluation]
}

private struct FabricatedCard: Codable {
    let id: String
    let fields: [String]
}

// MARK: - Normalization

/// Lowercase and strip ALL whitespace so OCR spacing variance does not break
/// substring matching ("+86-139 0000" vs "+86-1390000", "www. a.com" etc.).
private func normalize(_ s: String) -> String {
    s.lowercased().filter { !$0.isWhitespace }
}

// MARK: - Main

private func parseArguments() -> (datasetDir: String, groundTruthPath: String, outputPath: String?) {
    let args = CommandLine.arguments
    func value(after key: String) -> String? {
        guard let i = args.firstIndex(of: key), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    let datasetDir = value(after: "--dataset") ?? "dataset/cards"
    let groundTruthPath = value(after: "--ground-truth") ?? "dataset/ground_truth.json"
    let outputPath = value(after: "--output")
    return (datasetDir, groundTruthPath, outputPath)
}

private func loadCGImage(at path: String) -> CGImage? {
    let url = URL(fileURLWithPath: path)
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
        return nil
    }
    return image
}

private func main() throws {
    let args = parseArguments()

    let gtData = try Data(contentsOf: URL(fileURLWithPath: args.groundTruthPath))
    let gt = try JSONDecoder().decode(GroundTruthFile.self, from: gtData)
    let service = CardVisionService()

    var perCard: [CardEvaluation] = []
    var fieldTotals: [String: (expected: Int, hit: Int)] = [:]
    var extractionTotals: [String: (expected: Int, hit: Int)] = [:]
    var correctionCount = 0
    var cardsFlaggedForReview = 0
    var fabricatedCount = 0
    var fabricatedCards: [FabricatedCard] = []
    let extractor = CardFieldExtractor()

    for card in gt.cards {
        let pngPath = (args.datasetDir as NSString).appendingPathComponent("\(card.id).png")
        guard let cgImage = loadCGImage(at: pngPath) else {
            perCard.append(CardEvaluation(
                id: card.id, detected: false, lineCount: 0, averageConfidence: 0,
                recognizedText: "<image load failed>", fields: [], extractionFields: [],
                extractionCard: [:], needsReviewCount: 0, appliedQuarterTurns: 0,
                orientationConfidences: [], orientationHorizontalRatios: [],
                orientationCharacterCounts: [], orientationFieldMatchCounts: [],
                orientationTextPreviews: []
            ))
            continue
        }

        let result = try service.process(cgImage: cgImage)
        let recognized = result.ocr.recognizedText
        let normalizedText = normalize(recognized)

        var fields: [FieldMatch] = []
        var extractionFields: [FieldMatch] = []
        var extractionCard: [String: String] = [:]

        let extraction = extractor.extract(from: result.ocr)
        correctionCount += extraction.warnings.count
        if !extraction.needsReview.isEmpty {
            cardsFlaggedForReview += 1
        }
        // Fabrication check (T09): every uncorrected value must be traceable to
        // its raw OCR line. Uses the extractor's own trace rule so phone
        // separator rewrites are not counted as fabrication.
        let fabricatedFields = extraction.fields
            .filter { !$0.corrected && !Normalization.traceable($0.text, in: $0.rawLine) }
            .map(\.field.rawValue)
        fabricatedCount += fabricatedFields.count
        if !fabricatedFields.isEmpty {
            fabricatedCards.append(FabricatedCard(id: card.id, fields: fabricatedFields))
        }
        for key in FieldKey.allCases {
            let value = extraction.card[key]
            extractionCard[key.rawValue] = value.isEmpty ? nil : value
        }

        for (field, expected) in card.ground_truth where !expected.isEmpty {
            let matched = !normalize(expected).isEmpty && normalizedText.contains(normalize(expected))
            fields.append(FieldMatch(field: field, expected: expected, matched: matched))
            var total = fieldTotals[field] ?? (0, 0)
            total.expected += 1
            if matched { total.hit += 1 }
            fieldTotals[field] = total

            // Extraction layer: compare the extracted field value (if any) to GT.
            let extractedValue = extractionCard[field] ?? ""
            let extractedMatched = !normalize(expected).isEmpty
                && !extractedValue.isEmpty
                && normalize(extractedValue).contains(normalize(expected))
            extractionFields.append(FieldMatch(field: field, expected: expected, matched: extractedMatched))
            var eTotal = extractionTotals[field] ?? (0, 0)
            eTotal.expected += 1
            if extractedMatched { eTotal.hit += 1 }
            extractionTotals[field] = eTotal
        }

        perCard.append(CardEvaluation(
            id: card.id,
            detected: result.cardRect != nil,
            lineCount: result.ocr.lines.count,
            averageConfidence: result.ocr.averageConfidence,
            recognizedText: recognized,
            fields: fields,
            extractionFields: extractionFields,
            extractionCard: extractionCard,
            needsReviewCount: extraction.needsReview.count,
            appliedQuarterTurns: result.appliedQuarterTurns,
            orientationConfidences: result.orientationConfidences,
            orientationHorizontalRatios: result.orientationHorizontalRatios,
            orientationCharacterCounts: result.orientationCharacterCounts,
            orientationFieldMatchCounts: result.orientationFieldMatchCounts,
            orientationTextPreviews: result.orientationTextPreviews
        ))
    }

    let detectedCount = perCard.filter(\.detected).count
    let confidenceSum = perCard.reduce(0.0) { $0 + $1.averageConfidence }
    let averageConfidence = perCard.isEmpty ? 0 : confidenceSum / Double(perCard.count)

    var fieldRecall: [String: FieldStat] = [:]
    var overallExpected = 0
    var overallHit = 0
    for (field, total) in fieldTotals.sorted(by: { $0.key < $1.key }) {
        fieldRecall[field] = FieldStat(
            expected: total.expected,
            hit: total.hit,
            recall: total.expected == 0 ? 0 : Double(total.hit) / Double(total.expected)
        )
        overallExpected += total.expected
        overallHit += total.hit
    }

    var extractionRecall: [String: FieldStat] = [:]
    var extractionExpected = 0
    var extractionHit = 0
    for (field, total) in extractionTotals.sorted(by: { $0.key < $1.key }) {
        extractionRecall[field] = FieldStat(
            expected: total.expected,
            hit: total.hit,
            recall: total.expected == 0 ? 0 : Double(total.hit) / Double(total.expected)
        )
        extractionExpected += total.expected
        extractionHit += total.hit
    }

    let summary = Summary(
        tool: "CardDatasetEvaluator",
        engine: "Apple Vision (VNDetectRectanglesRequest + VNRecognizeTextRequest)",
        engineParams: [
            "recognitionLanguages": "zh-Hans,en-US",
            "usesLanguageCorrection": "false",
            "recognitionLevel": "accurate"
        ],
        datasetVersion: gt.dataset_version,
        totalCards: perCard.count,
        detectedCount: detectedCount,
        detectionRate: perCard.isEmpty ? 0 : Double(detectedCount) / Double(perCard.count),
        averageLineConfidence: averageConfidence,
        fieldRecall: fieldRecall,
        overallFieldRecall: overallExpected == 0 ? 0 : Double(overallHit) / Double(overallExpected),
        extraction: ExtractionStat(
            fieldRecall: extractionRecall,
            overallFieldRecall: extractionExpected == 0 ? 0 : Double(extractionHit) / Double(extractionExpected),
            overallExpected: extractionExpected,
            overallHit: extractionHit,
            correctionCount: correctionCount,
            cardsFlaggedForReview: cardsFlaggedForReview
        )
    )

    let failures = perCard.filter { card in
        card.fields.contains { !$0.matched } || !card.detected
    }

    let report = Report(
        date: ISO8601DateFormatter().string(from: Date()),
        summary: summary,
        fabricated: fabricatedCount,
        fabricatedCards: fabricatedCards,
        failures: failures,
        perCard: perCard
    )

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let json = try encoder.encode(report)
    if let outputPath = args.outputPath {
        try json.write(to: URL(fileURLWithPath: outputPath))
        print("report written to \(outputPath)")
    }
    print(String(data: json, encoding: .utf8) ?? "")
}

try main()
