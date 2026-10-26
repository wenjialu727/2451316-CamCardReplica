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
private struct CardEvaluation: Codable {
    let id: String
    let detected: Bool
    let lineCount: Int
    let averageConfidence: Double
    let recognizedText: String
    let fields: [FieldMatch]
}

private struct FieldMatch: Codable {
    let field: String
    let expected: String
    let matched: Bool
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
}

private struct FieldStat: Codable {
    let expected: Int
    let hit: Int
    let recall: Double
}

private struct Report: Codable {
    let date: String
    let summary: Summary
    let failures: [CardEvaluation]
    let perCard: [CardEvaluation]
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

    for card in gt.cards {
        let pngPath = (args.datasetDir as NSString).appendingPathComponent("\(card.id).png")
        guard let cgImage = loadCGImage(at: pngPath) else {
            perCard.append(CardEvaluation(
                id: card.id, detected: false, lineCount: 0, averageConfidence: 0,
                recognizedText: "<image load failed>", fields: []
            ))
            continue
        }

        let result = try service.process(cgImage: cgImage)
        let recognized = result.ocr.recognizedText
        let normalizedText = normalize(recognized)

        var fields: [FieldMatch] = []
        for (field, expected) in card.ground_truth where !expected.isEmpty {
            let matched = !normalize(expected).isEmpty && normalizedText.contains(normalize(expected))
            fields.append(FieldMatch(field: field, expected: expected, matched: matched))
            var total = fieldTotals[field] ?? (0, 0)
            total.expected += 1
            if matched { total.hit += 1 }
            fieldTotals[field] = total
        }

        perCard.append(CardEvaluation(
            id: card.id,
            detected: result.cardRect != nil,
            lineCount: result.ocr.lines.count,
            averageConfidence: result.ocr.averageConfidence,
            recognizedText: recognized,
            fields: fields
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
        overallFieldRecall: overallExpected == 0 ? 0 : Double(overallHit) / Double(overallExpected)
    )

    let failures = perCard.filter { card in
        card.fields.contains { !$0.matched } || !card.detected
    }

    let report = Report(
        date: ISO8601DateFormatter().string(from: Date()),
        summary: summary,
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
