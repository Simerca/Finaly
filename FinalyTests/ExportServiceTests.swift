import Foundation
import SwiftData
import Testing
@testable import Finaly

@MainActor
struct ExportServiceTests {
    private let service = LiveExportService()

    private func makeContext() throws -> ModelContext {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: Asset.self, PriceSnapshot.self, configurations: config)
        return ModelContext(container)
    }

    @Test func csvHeaderIsPresent() throws {
        let data = try service.render(assets: [], format: .csv)
        let content = String(data: data, encoding: .utf8) ?? ""
        #expect(content.contains("id,name,ticker,kind,currencyCode"))
    }

    @Test func csvExportsRowPerAsset() throws {
        let context = try makeContext()
        let apple = Asset(name: "Apple", ticker: "AAPL", kind: .stock, quantity: 10, costBasis: 150)
        let cash = Asset(name: "Livret A", kind: .cash, quantity: 1, costBasis: 5_000)
        [apple, cash].forEach(context.insert)
        let exportable = [ExportableAsset(asset: apple), ExportableAsset(asset: cash)]

        let data = try service.render(assets: exportable, format: .csv)
        let lines = String(data: data, encoding: .utf8)!
            .split(separator: "\n", omittingEmptySubsequences: true)

        #expect(lines.count == 3)
        #expect(lines[1].contains("Apple"))
        #expect(lines[2].contains("Livret A"))
    }

    @Test func csvEscapesCommasInNames() throws {
        let context = try makeContext()
        let asset = Asset(name: "Hello, World", kind: .other, quantity: 1, costBasis: 0)
        context.insert(asset)

        let data = try service.render(assets: [ExportableAsset(asset: asset)], format: .csv)
        let content = String(data: data, encoding: .utf8)!
        #expect(content.contains("\"Hello, World\""))
    }

    @Test func csvIncludesLatestSnapshotWhenAvailable() throws {
        let context = try makeContext()
        let asset = Asset(name: "Apple", ticker: "AAPL", kind: .stock, quantity: 10, costBasis: 150)
        context.insert(asset)
        let snap = PriceSnapshot(date: Date(timeIntervalSince1970: 1_700_000_000), unitPrice: 185, asset: asset)
        context.insert(snap)

        let data = try service.render(assets: [ExportableAsset(asset: asset)], format: .csv)
        let content = String(data: data, encoding: .utf8)!
        #expect(content.contains("185"))
    }

    @Test func jsonIsValidAndDecodableBackToDTO() throws {
        let context = try makeContext()
        let asset = Asset(name: "Apple", ticker: "AAPL", kind: .stock, quantity: 10, costBasis: 150)
        context.insert(asset)
        context.insert(PriceSnapshot(date: .now, unitPrice: 180, asset: asset))

        let data = try service.render(assets: [ExportableAsset(asset: asset)], format: .json)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode([ExportableAsset].self, from: data)

        #expect(decoded.count == 1)
        #expect(decoded.first?.name == "Apple")
        #expect(decoded.first?.ticker == "AAPL")
        #expect(decoded.first?.snapshots.count == 1)
        #expect(decoded.first?.snapshots.first?.unitPrice == 180)
    }

    @Test func jsonEmptyListProducesValidArray() throws {
        let data = try service.render(assets: [], format: .json)
        let decoded = try JSONDecoder().decode([ExportableAsset].self, from: data)
        #expect(decoded.isEmpty)
    }

    @Test func temporaryFileIsCreatedWithCorrectExtension() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 10)
        context.insert(asset)

        let csvURL = try service.exportToTemporaryFile(assets: [ExportableAsset(asset: asset)], format: .csv)
        let jsonURL = try service.exportToTemporaryFile(assets: [ExportableAsset(asset: asset)], format: .json)

        #expect(csvURL.pathExtension == "csv")
        #expect(jsonURL.pathExtension == "json")
        #expect(FileManager.default.fileExists(atPath: csvURL.path))
        #expect(FileManager.default.fileExists(atPath: jsonURL.path))

        try? FileManager.default.removeItem(at: csvURL)
        try? FileManager.default.removeItem(at: jsonURL)
    }

    @Test func exportableAssetCapturesTagsAndSortedSnapshots() throws {
        let context = try makeContext()
        let asset = Asset(name: "A", kind: .stock, quantity: 1, costBasis: 10, tags: ["PEA", "2026"])
        context.insert(asset)
        context.insert(PriceSnapshot(date: Date(timeIntervalSince1970: 2_000), unitPrice: 30, asset: asset))
        context.insert(PriceSnapshot(date: Date(timeIntervalSince1970: 1_000), unitPrice: 20, asset: asset))

        let dto = ExportableAsset(asset: asset)
        #expect(dto.tags == ["PEA", "2026"])
        #expect(dto.snapshots.map(\.unitPrice) == [20, 30])
    }
}
