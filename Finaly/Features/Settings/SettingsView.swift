import OSLog
import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Query private var assets: [Asset]
    @AppStorage(CurrencyPreference.userDefaultsKey) private var preferredCurrency: String = CurrencyPreference.stored
    @State private var exportURL: URL?
    @State private var exportError: String?
    private let service: ExportService = LiveExportService()

    var body: some View {
        NavigationStack {
            Form {
                currencySection
                exportSection
                aboutSection
            }
            .formStyle(.grouped)
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Terminé") { dismiss() }
                }
            }
            .alert("Export impossible", isPresented: errorBinding) {
                Button("OK", role: .cancel) { exportError = nil }
            } message: {
                Text(exportError ?? "")
            }
        }
    }

    private var currencySection: some View {
        Section {
            Picker(selection: $preferredCurrency) {
                ForEach(CurrencyPreference.supported, id: \.self) { code in
                    HStack {
                        Text(code).monospaced()
                        Text(CurrencyPreference.displayName(for: code))
                            .foregroundStyle(.secondary)
                    }
                    .tag(code)
                }
            } label: {
                Label("Devise d'affichage", systemImage: "dollarsign.arrow.circlepath")
            }
            .pickerStyle(.navigationLink)
        } header: {
            Text("Préférences")
        } footer: {
            Text("Toutes les valeurs sont converties dans cette devise via les taux de la Banque Centrale Européenne.")
        }
    }

    private var exportSection: some View {
        Section {
            exportButton(format: .csv)
            exportButton(format: .json)
        } header: {
            Text("Exporter mes données")
        } footer: {
            Text("Vos actifs et leur historique sont exportés dans un fichier partageable. Aucune donnée ne quitte l'appareil à moins que vous ne la partagiez explicitement.")
        }
    }

    @ViewBuilder
    private func exportButton(format: ExportFormat) -> some View {
        Button {
            prepareExport(format: format)
        } label: {
            HStack {
                Label("Exporter en \(format.displayName)", systemImage: "square.and.arrow.up")
                Spacer()
                Text("\(assets.count) actifs")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(.plain)
        .disabled(assets.isEmpty)
    }

    private var aboutSection: some View {
        Section {
            LabeledContent("Version", value: appVersion)
            LabeledContent("Build", value: buildNumber)
            Link(destination: URL(string: "https://github.com")!) {
                Label("Code source", systemImage: "chevron.left.forwardslash.chevron.right")
            }
        } header: {
            Text("À propos")
        } footer: {
            Text("Finaly — open source, local-first, zéro télémétrie.")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { exportError != nil },
            set: { if !$0 { exportError = nil } }
        )
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
    }

    private func prepareExport(format: ExportFormat) {
        do {
            let exportable = assets.map(ExportableAsset.init)
            exportURL = try service.exportToTemporaryFile(assets: exportable, format: format)
            if let url = exportURL {
                present(url: url)
            }
        } catch {
            AppLogger.persistence.error("Export failed: \(error.localizedDescription, privacy: .public)")
            exportError = error.localizedDescription
        }
    }

    private func present(url: URL) {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root = scene.windows.first?.rootViewController else { return }
        let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        activity.popoverPresentationController?.sourceView = root.view
        root.topmostViewController.present(activity, animated: true)
    }
}

private extension UIViewController {
    var topmostViewController: UIViewController {
        if let presented = presentedViewController {
            return presented.topmostViewController
        }
        if let nav = self as? UINavigationController, let top = nav.visibleViewController {
            return top.topmostViewController
        }
        if let tab = self as? UITabBarController, let selected = tab.selectedViewController {
            return selected.topmostViewController
        }
        return self
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: [Asset.self, PriceSnapshot.self], inMemory: true)
}
