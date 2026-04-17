import Foundation

nonisolated struct LiveFXService: FXService {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchRates(base: String) async throws -> FXRates {
        let upperBase = base.uppercased()
        guard let url = URL(string: "https://api.frankfurter.app/latest?from=\(upperBase)") else {
            throw FXError.network
        }
        var request = URLRequest(url: url, cachePolicy: .returnCacheDataElseLoad, timeoutInterval: 4)
        request.httpShouldHandleCookies = false
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        do {
            let (responseData, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                throw FXError.network
            }
            data = responseData
        } catch let error as FXError {
            throw error
        } catch {
            throw FXError.network
        }

        do {
            let decoded = try JSONDecoder().decode(FrankfurterResponse.self, from: data)
            let decimalRates = decoded.rates.mapValues { Decimal($0) }
            return FXRates(
                base: decoded.base.uppercased(),
                rates: decimalRates,
                updatedAt: .now
            )
        } catch {
            throw FXError.decoding
        }
    }
}

nonisolated struct MockFXService: FXService {
    private let rates: FXRates?
    private let error: FXError?

    init(rates: FXRates? = MockFXService.defaultRates, error: FXError? = nil) {
        self.rates = rates
        self.error = error
    }

    func fetchRates(base: String) async throws -> FXRates {
        if let error { throw error }
        guard let rates else { throw FXError.network }
        return rates
    }

    static let defaultRates = FXRates(
        base: "EUR",
        rates: [
            "USD": Decimal(string: "1.08")!,
            "GBP": Decimal(string: "0.85")!,
            "CHF": Decimal(string: "0.95")!,
            "JPY": Decimal(string: "160.5")!,
            "CAD": Decimal(string: "1.45")!,
            "AUD": Decimal(string: "1.62")!
        ],
        updatedAt: .now
    )
}

private nonisolated struct FrankfurterResponse: Decodable {
    let base: String
    let rates: [String: Double]
}
