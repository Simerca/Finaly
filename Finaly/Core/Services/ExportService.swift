import Foundation

nonisolated enum ExportFormat: String, Sendable, CaseIterable, Identifiable {
    case csv
    case json

    var id: String { rawValue }

    var fileExtension: String { rawValue }

    var displayName: String {
        switch self {
        case .csv: "CSV"
        case .json: "JSON"
        }
    }

    var mimeType: String {
        switch self {
        case .csv: "text/csv"
        case .json: "application/json"
        }
    }
}

nonisolated enum ExportError: Error, Sendable, Equatable {
    case encoding
    case write(String)
}

nonisolated protocol ExportService: Sendable {
    func render(assets: [ExportableAsset], format: ExportFormat) throws -> Data
    func exportToTemporaryFile(assets: [ExportableAsset], format: ExportFormat) throws -> URL
}

nonisolated struct LiveExportService: ExportService {
    init() {}

    func render(assets: [ExportableAsset], format: ExportFormat) throws -> Data {
        switch format {
        case .csv: try Self.csvData(from: assets)
        case .json: try Self.jsonData(from: assets)
        }
    }

    func exportToTemporaryFile(assets: [ExportableAsset], format: ExportFormat) throws -> URL {
        let data = try render(assets: assets, format: format)
        let fileName = "finaly-portfolio-\(Self.timestamp()).\(format.fileExtension)"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            throw ExportError.write(error.localizedDescription)
        }
        return url
    }

    private static func csvData(from assets: [ExportableAsset]) throws -> Data {
        var rows: [String] = [
            "id,name,ticker,kind,currencyCode,quantity,costBasis,tags,createdAt,updatedAt,latestSnapshotDate,latestUnitPrice"
        ]
        let formatter = ISO8601DateFormatter()
        for asset in assets {
            let tags = asset.tags.joined(separator: ";")
            let latest = asset.snapshots.last
            rows.append([
                asset.id.uuidString,
                escapeCSV(asset.name),
                escapeCSV(asset.ticker ?? ""),
                asset.kind,
                asset.currencyCode,
                decimalString(asset.quantity),
                decimalString(asset.costBasis),
                escapeCSV(tags),
                formatter.string(from: asset.createdAt),
                formatter.string(from: asset.updatedAt),
                latest.map { formatter.string(from: $0.date) } ?? "",
                latest.map { decimalString($0.unitPrice) } ?? ""
            ].joined(separator: ","))
        }
        let content = rows.joined(separator: "\n") + "\n"
        guard let data = content.data(using: .utf8) else {
            throw ExportError.encoding
        }
        return data
    }

    private static func jsonData(from assets: [ExportableAsset]) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        do {
            return try encoder.encode(assets)
        } catch {
            throw ExportError.encoding
        }
    }

    private static func escapeCSV(_ value: String) -> String {
        if value.contains(",") || value.contains("\"") || value.contains("\n") {
            return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return value
    }

    private static func decimalString(_ value: Decimal) -> String {
        var copy = value
        return NSDecimalString(&copy, NSLocale.system)
    }

    private static func timestamp() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: .now)
    }
}
