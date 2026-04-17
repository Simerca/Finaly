import OSLog

nonisolated enum AppLogger {
    static let persistence = Logger(subsystem: "com.Simerca.Finaly", category: "persistence")
    static let dashboard = Logger(subsystem: "com.Simerca.Finaly", category: "dashboard")
    static let pricing = Logger(subsystem: "com.Simerca.Finaly", category: "pricing")
}
