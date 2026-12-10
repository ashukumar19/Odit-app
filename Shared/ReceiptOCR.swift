import UIKit
import Vision

enum ReceiptOCR {
    /// Text rows from top to bottom. Words on the same row are joined left to right,
    /// so "Total        ₹250" comes back as one line.
    static func lines(from image: UIImage) async throws -> [String] {
        guard let cgImage = image.cgImage else { return [] }

        return try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
            return ReceiptOCR.group(request.results ?? [])
        }.value
    }

    private static func group(_ observations: [VNRecognizedTextObservation]) -> [String] {
        // Vision's origin is bottom-left, so a larger midY means higher on screen.
        let sorted = observations.sorted { $0.boundingBox.midY > $1.boundingBox.midY }

        var rows: [[VNRecognizedTextObservation]] = []
        for item in sorted {
            if let first = rows.last?.first,
               abs(first.boundingBox.midY - item.boundingBox.midY) < 0.012 {
                rows[rows.count - 1].append(item)
            } else {
                rows.append([item])
            }
        }
        return rows.map { row in
            row.sorted { $0.boundingBox.minX < $1.boundingBox.minX }
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: " ")
        }
    }
}
