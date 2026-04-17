import Foundation
import SwiftData

extension ModelContainer {
    static func finaly(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([Asset.self, PriceSnapshot.self])
        let config = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory
        )
        return try ModelContainer(for: schema, configurations: config)
    }
}
