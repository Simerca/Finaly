import SwiftUI

struct CurrencyPickerView: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    private static let suggested = ["EUR", "USD", "GBP", "CHF", "JPY"]

    private static let allCodes: [String] = {
        Locale.Currency.isoCurrencies
            .map(\.identifier)
            .filter { !suggested.contains($0) }
            .sorted()
    }()

    var body: some View {
        List {
            if search.isEmpty {
                Section("Suggérées") {
                    ForEach(Self.suggested, id: \.self) { row(for: $0) }
                }
                Section("Toutes") {
                    ForEach(Self.allCodes, id: \.self) { row(for: $0) }
                }
            } else {
                ForEach(filteredCodes, id: \.self) { row(for: $0) }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always))
        .navigationTitle("Devise")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(for code: String) -> some View {
        Button {
            selection = code
            dismiss()
        } label: {
            HStack(spacing: Spacing.md) {
                Text(code)
                    .font(.body.monospaced())
                    .foregroundStyle(.primary)
                    .frame(width: 48, alignment: .leading)
                Text(localizedName(for: code))
                    .font(.body)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
                if code == selection {
                    Image(systemName: "checkmark")
                        .foregroundStyle(.tint)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(code), \(localizedName(for: code))")
        .accessibilityAddTraits(code == selection ? .isSelected : [])
    }

    private var filteredCodes: [String] {
        let query = search.uppercased()
        let all = Self.suggested + Self.allCodes
        return all.filter { code in
            code.contains(query) || localizedName(for: code).localizedCaseInsensitiveContains(search)
        }
    }

    private func localizedName(for code: String) -> String {
        Locale.current.localizedString(forCurrencyCode: code) ?? code
    }
}

#Preview {
    NavigationStack {
        CurrencyPickerView(selection: .constant("EUR"))
    }
}
