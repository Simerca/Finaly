import SwiftData
import SwiftUI

struct AddAssetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel = AddAssetViewModel()
    @FocusState private var focusedField: Field?

    private enum Field: Hashable { case name, ticker, quantity, costBasis }

    var body: some View {
        NavigationStack {
            Form {
                typeSection
                identitySection
                if !viewModel.suggestions.isEmpty {
                    suggestionsSection
                }
                positionSection
                if let message = inlineErrorMessage {
                    Section {
                        Text(message)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Nouvel actif")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") { save() }
                        .buttonStyle(.glassProminent)
                        .disabled(!viewModel.isSubmittable)
                }
            }
            .sensoryFeedback(.success, trigger: viewModel.didSaveAt)
            .sensoryFeedback(.error, trigger: viewModel.saveError)
            .onChange(of: viewModel.didSaveAt) { _, value in
                if value != nil { dismiss() }
            }
            .onAppear { focusedField = .name }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var typeSection: some View {
        Section {
            Picker("Type", selection: bindingForKind) {
                ForEach(AssetKind.allCases) { kind in
                    Label(kind.displayName, systemImage: kind.symbolName).tag(kind)
                }
            }
            .pickerStyle(.menu)
        }
    }

    private var identitySection: some View {
        Section(viewModel.form.kind.identitySectionTitle) {
            TextField("Nom", text: bindingForName)
                .focused($focusedField, equals: .name)
                .submitLabel(.next)
                .accessibilityLabel("Nom de l'actif, requis")

            if viewModel.form.kind.supportsTicker {
                TextField(viewModel.form.kind.tickerPlaceholder, text: $viewModel.form.ticker)
                    .focused($focusedField, equals: .ticker)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .accessibilityLabel("Ticker, optionnel")
            }
        }
    }

    private var suggestionsSection: some View {
        Section {
            ForEach(viewModel.suggestions) { suggestion in
                Button {
                    focusedField = nil
                    withAnimation(reduceMotion ? nil : .smooth(duration: 0.2)) {
                        viewModel.applySuggestion(suggestion)
                    }
                } label: {
                    HStack(spacing: Spacing.md) {
                        AssetIcon(ticker: suggestion.ticker, kind: suggestion.kind, size: 32)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(suggestion.name)
                                .font(.body)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                            Text("\(suggestion.ticker) · \(suggestion.kind.displayName)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: Spacing.sm)
                        if let quote = viewModel.suggestionPrices[suggestion.id] {
                            Text(quote.unitPrice.money(in: quote.currency))
                                .font(.callout.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        } else {
                            ProgressView()
                                .controlSize(.mini)
                                .opacity(0.5)
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(accessibilityLabel(for: suggestion))
            }
        } header: {
            HStack {
                Text("Suggestions")
                Spacer()
                if viewModel.isSearching {
                    ProgressView().controlSize(.mini)
                }
            }
        }
    }

    private func accessibilityLabel(for suggestion: TickerSearchResult) -> String {
        var parts: [String] = [
            suggestion.name,
            suggestion.ticker,
            suggestion.kind.displayName
        ]
        if let quote = viewModel.suggestionPrices[suggestion.id] {
            parts.append("cours \(quote.unitPrice.money(in: quote.currency))")
        }
        return parts.joined(separator: ", ")
    }

    private var positionSection: some View {
        Section("Position") {
            if viewModel.form.kind.showsQuantity {
                LabeledContent("Quantité") {
                    TextField("0", value: $viewModel.form.quantity, format: quantityFormat)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .focused($focusedField, equals: .quantity)
                }
            }

            LabeledContent(viewModel.form.kind.costBasisLabel) {
                HStack(spacing: Spacing.xs) {
                    TextField("0", value: $viewModel.form.costBasis, format: amountFormat)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .focused($focusedField, equals: .costBasis)
                    Text(viewModel.form.currencyCode)
                        .font(.body.monospaced())
                        .foregroundStyle(.secondary)
                }
            }

            NavigationLink {
                CurrencyPickerView(selection: $viewModel.form.currencyCode)
            } label: {
                LabeledContent("Devise", value: viewModel.form.currencyCode)
            }
        }
    }

    private var bindingForName: Binding<String> {
        Binding(
            get: { viewModel.form.name },
            set: { newValue in
                viewModel.form.name = newValue
                viewModel.onNameChanged()
            }
        )
    }

    private var bindingForKind: Binding<AssetKind> {
        Binding(
            get: { viewModel.form.kind },
            set: { newValue in
                withAnimation(reduceMotion ? nil : .smooth(duration: 0.25)) {
                    viewModel.form.kind = newValue
                }
                viewModel.dismissSuggestions()
            }
        )
    }

    private var quantityFormat: Decimal.FormatStyle {
        .number.precision(.fractionLength(0...8))
    }

    private var amountFormat: Decimal.FormatStyle {
        .number.precision(.fractionLength(0...2))
    }

    private var inlineErrorMessage: String? {
        guard case .persistence(let message) = viewModel.saveError else { return nil }
        return "Impossible d'enregistrer l'actif : \(message)"
    }

    private func save() {
        viewModel.submit(using: modelContext)
    }
}

#Preview {
    AddAssetView()
        .modelContainer(for: [Asset.self, PriceSnapshot.self], inMemory: true)
}
