import OSLog
import SwiftData
import SwiftUI

@main
struct FinalyApp: App {
    private let container: ModelContainer?

    init() {
        URLCache.shared = URLCache(
            memoryCapacity: 10 * 1024 * 1024,
            diskCapacity: 50 * 1024 * 1024,
            directory: nil
        )
        do {
            container = try ModelContainer.finaly()
        } catch {
            AppLogger.persistence.error("ModelContainer init failed: \(error.localizedDescription)")
            container = try? ModelContainer.finaly(inMemory: true)
        }
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                DashboardView()
                    .modelContainer(container)
            } else {
                PersistenceFailureView()
            }
        }
    }
}

private struct PersistenceFailureView: View {
    var body: some View {
        ContentUnavailableView(
            "Données indisponibles",
            systemImage: "externaldrive.badge.exclamationmark",
            description: Text("Finaly ne peut pas accéder à votre portefeuille. Redémarrez l'app ou réinstallez-la.")
        )
    }
}
