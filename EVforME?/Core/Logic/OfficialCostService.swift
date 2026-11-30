//
//  OfficialCostService.swift
//  EVforME?
//
//  Prezzi energia aggiornati all’apertura app da fonti pubbliche IT/EU.
//  Fallback: ultima cache → JSON in bundle. Errori di rete: silenziosi.
//

import Foundation

/// Provenienza dei prezzi energia in uso.
enum EnergyCostsOrigin: Equatable {
    case live(Date)
    case cache(updatedAt: String?)
    case bundle(updatedAt: String?)
}

final class OfficialCostService {
    static let shared = OfficialCostService()

    private enum Keys {
        /// v2: invalida cache con prezzi pre-audit (benzina 1,739 / elec fascia sbagliata).
        static let cachedCosts = "evforme.officialCosts.cached.v2"
        static let lastFetchAt = "evforme.officialCosts.lastFetchAt"
        static let mimitETag = "evforme.mimit.csv.etag"
        static let mimitLastModified = "evforme.mimit.csv.lastModified"
        static let mimitFetchedDay = "evforme.mimit.csv.fetchedDay"
    }

    private let defaults: UserDefaults
    private let session: URLSession
    /// When true, XCTest hosts still hit the injected session (for offline stubs).
    private let allowNetworkUnderXCTest: Bool

    private(set) var lastOrigin: EnergyCostsOrigin = .bundle(updatedAt: nil)

    private init() {
        defaults = .standard
        allowNetworkUnderXCTest = false
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 25
        config.timeoutIntervalForResource = 45
        // Offline: fail fast → cache/bundle (no long hang).
        config.waitsForConnectivity = false
        session = URLSession(configuration: config)
    }

    /// Init interno per i test (sessione/defaults iniettati).
    init(session: URLSession, defaults: UserDefaults, allowNetworkUnderXCTest: Bool) {
        self.session = session
        self.defaults = defaults
        self.allowNetworkUnderXCTest = allowNetworkUnderXCTest
    }

    /// Sempre: override API (opz.) → fonti pubbliche → cache → bundle.
    /// MIMIT CSV: al massimo 1 download/giorno (cache file + ETag/If-Modified-Since).
    func fetchLatest() async -> OfficialEnergyCosts? {
        // Under XCTest the app host also launches; skip huge MIMIT CSV by default
        // to avoid flaky malloc crashes on older simulator runtimes (e.g. iOS 18.x).
        let underXCTest = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        let allowNetwork = !underXCTest || allowNetworkUnderXCTest

        if allowNetwork, let api = await fetchLegacyAPIOverride() {
            persistCache(api)
            lastOrigin = .live(Date())
            return api
        }
        if allowNetwork, let live = await fetchFromPublicSources() {
            persistCache(live)
            lastOrigin = .live(Date())
            return live
        }
        if let cached = loadCache() {
            lastOrigin = .cache(updatedAt: cached.updatedAt)
            return cached
        }
        if let bundled = loadBundled() {
            lastOrigin = .bundle(updatedAt: bundled.updatedAt)
            return bundled
        }
        return nil
    }

    private var mimitCSVCacheURL: URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let folder = dir.appendingPathComponent("EVforME", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("mimit_prezzo_alle_8.csv")
    }

    private var todayDayKey: String {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    var lastSuccessfulFetchDate: Date? {
        guard let t = defaults.object(forKey: Keys.lastFetchAt) as? TimeInterval else { return nil }
        return Date(timeIntervalSince1970: t)
    }

    /// Cache → bundle (no network). Preferisce il bundle se più recente della cache.
    func cachedOrBundledCosts() -> OfficialEnergyCosts? {
        let cached = loadCache()
        let bundled = loadBundled()
        switch (cached, bundled) {
        case (nil, let b?):
            lastOrigin = .bundle(updatedAt: b.updatedAt)
            return b
        case (let c?, nil):
            lastOrigin = .cache(updatedAt: c.updatedAt)
            return c
        case (let c?, let b?):
            if Self.isUpdatedAt(b.updatedAt, newerThan: c.updatedAt) {
                lastOrigin = .bundle(updatedAt: b.updatedAt)
                return b
            }
            lastOrigin = .cache(updatedAt: c.updatedAt)
            return c
        case (nil, nil):
            return nil
        }
    }

    /// Data `updatedAt` ISO → stringa locale medium (solo data).
    static func formatUpdatedAtForDisplay(_ updatedAt: String?) -> String? {
        guard let updatedAt, !updatedAt.isEmpty else { return nil }
        let parsed = parseUpdatedAt(updatedAt)
        guard let parsed else { return nil }
        let formatter = DateFormatter()
        formatter.locale = .current
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: parsed)
    }

    /// Label discreta per InputView in base a `lastOrigin`.
    static func freshnessLabel(for origin: EnergyCostsOrigin, now: Date = Date()) -> String {
        switch origin {
        case .live(let date):
            let minutes = Int(now.timeIntervalSince(date) / 60)
            if minutes < 2 {
                return L10n.pricesFreshJustNow
            }
            if minutes < 24 * 60 {
                return L10n.pricesFreshMinutesAgo(minutes)
            }
            if let formatted = formatUpdatedAtForDisplay(
                ISO8601DateFormatter().string(from: date)
            ) {
                return L10n.pricesFreshAsOf(formatted)
            }
            return L10n.pricesFreshOfflineGeneric
        case .cache(let updatedAt), .bundle(let updatedAt):
            if let formatted = formatUpdatedAtForDisplay(updatedAt) {
                return L10n.pricesFreshAsOf(formatted)
            }
            return L10n.pricesFreshOfflineGeneric
        }
    }

    private static func parseUpdatedAt(_ raw: String) -> Date? {
        let withFrac = ISO8601DateFormatter()
        withFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = withFrac.date(from: raw) { return d }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        if let d = plain.date(from: raw) { return d }
        // Bundle: "2026-10-19T00:00:00+00:00" — some parsers need timezone colon fix
        let posix = DateFormatter()
        posix.locale = Locale(identifier: "en_US_POSIX")
        posix.dateFormat = "yyyy-MM-dd'T'HH:mm:ssXXXXX"
        return posix.date(from: raw)
    }

    private static func isUpdatedAt(_ lhs: String?, newerThan rhs: String?) -> Bool {
        guard let lhs, !lhs.isEmpty else { return false }
        guard let rhs, !rhs.isEmpty else { return true }
        return lhs > rhs
    }

    private func fetchLegacyAPIOverride() async -> OfficialEnergyCosts? {
        guard !Defaults.officialEnergyCostsRemoteURL.isEmpty,
              let url = URL(string: Defaults.officialEnergyCostsRemoteURL) else {
            return nil
        }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                ErrorHandler.shared.recordSilently(
                    .serverError(statusCode),
                    context: .network
                )
                return nil
            }
            return try JSONDecoder().decode(OfficialEnergyCosts.self, from: data)
        } catch let urlError as URLError {
            ErrorHandler.shared.recordSilently(
                urlError.toAppError,
                context: .network
            )
            return nil
        } catch {
            ErrorHandler.shared.recordSilently(
                error,
                context: .network
            )
            return nil
        }
    }

    // MARK: - Public sources (stessa logica di scripts/fetch_official_energy_costs.py)

    private func fetchFromPublicSources() async -> OfficialEnergyCosts? {
        async let fuels = fetchMIMITFuelMedians()
        async let elec = fetchEurostatElectricityIT()
        let (fuelMedians, elecResult) = await (fuels, elec)
        guard let petrol = fuelMedians.petrol, let elecResult else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return OfficialEnergyCosts(
            country: "IT",
            currency: "EUR",
            fuelPricePerLiter: (petrol * 1000).rounded() / 1000,
            dieselPricePerLiter: fuelMedians.diesel.map { ($0 * 1000).rounded() / 1000 },
            lpgPricePerLiter: fuelMedians.lpg.map { ($0 * 1000).rounded() / 1000 },
            cngPricePerKg: fuelMedians.cng.map { ($0 * 1000).rounded() / 1000 },
            electricityPricePerKWh: (elecResult.price * 1000).rounded() / 1000,
            updatedAt: formatter.string(from: Date()),
            electricityPeriod: elecResult.period
        )
    }

    /// MIMIT prezzo_alle_8.csv — mediana benzina/gasolio/GPL/metano self-service.
    /// Max 1 download/giorno; parse off-main; fallback a cache file.
    private func fetchMIMITFuelMedians() async -> (
        petrol: Double?,
        diesel: Double?,
        lpg: Double?,
        cng: Double?
    ) {
        let cacheURL = mimitCSVCacheURL
        let day = todayDayKey
        if defaults.string(forKey: Keys.mimitFetchedDay) == day,
           FileManager.default.fileExists(atPath: cacheURL.path),
           let cachedData = try? Data(contentsOf: cacheURL) {
            return await parseMIMITMediansOffMain(cachedData)
        }

        guard let url = URL(string: Defaults.mimitFuelPricesCSVURL) else { return (nil, nil, nil, nil) }
        do {
            var request = URLRequest(url: url)
            request.cachePolicy = .reloadIgnoringLocalCacheData
            if let etag = defaults.string(forKey: Keys.mimitETag), !etag.isEmpty {
                request.setValue(etag, forHTTPHeaderField: "If-None-Match")
            }
            if let lm = defaults.string(forKey: Keys.mimitLastModified), !lm.isEmpty {
                request.setValue(lm, forHTTPHeaderField: "If-Modified-Since")
            }

            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                return await parseMIMITMediansFromDiskFallback(cacheURL)
            }

            if http.statusCode == 304,
               let cachedData = try? Data(contentsOf: cacheURL) {
                defaults.set(day, forKey: Keys.mimitFetchedDay)
                return await parseMIMITMediansOffMain(cachedData)
            }

            guard (200...299).contains(http.statusCode) else {
                ErrorHandler.shared.recordSilently(.fuelPriceFetchFailed, context: .network)
                return await parseMIMITMediansFromDiskFallback(cacheURL)
            }

            try? data.write(to: cacheURL, options: .atomic)
            if let etag = http.value(forHTTPHeaderField: "ETag") {
                defaults.set(etag, forKey: Keys.mimitETag)
            }
            if let lm = http.value(forHTTPHeaderField: "Last-Modified") {
                defaults.set(lm, forKey: Keys.mimitLastModified)
            }
            defaults.set(day, forKey: Keys.mimitFetchedDay)
            return await parseMIMITMediansOffMain(data)
        } catch let urlError as URLError {
            ErrorHandler.shared.recordSilently(urlError.toAppError, context: .network)
            return await parseMIMITMediansFromDiskFallback(cacheURL)
        } catch {
            ErrorHandler.shared.recordSilently(error, context: .network)
            return await parseMIMITMediansFromDiskFallback(cacheURL)
        }
    }

    private func parseMIMITMediansFromDiskFallback(_ cacheURL: URL) async -> (
        petrol: Double?,
        diesel: Double?,
        lpg: Double?,
        cng: Double?
    ) {
        guard let cachedData = try? Data(contentsOf: cacheURL) else { return (nil, nil, nil, nil) }
        return await parseMIMITMediansOffMain(cachedData)
    }

    private func parseMIMITMediansOffMain(_ data: Data) async -> (
        petrol: Double?,
        diesel: Double?,
        lpg: Double?,
        cng: Double?
    ) {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .utility).async {
                continuation.resume(returning: Self.parseMIMITFuelMedians(from: data))
            }
        }
    }

    /// Parsing MIMIT CSV (testabile). Colonne: …|descCarburante|prezzo|isSelf|…
    static func parseMIMITFuelMedians(from data: Data) -> (
        petrol: Double?,
        diesel: Double?,
        lpg: Double?,
        cng: Double?
    ) {
        guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            return (nil, nil, nil, nil)
        }
        var petrol: [Double] = []
        var diesel: [Double] = []
        var lpgSelf: [Double] = []
        var lpgServito: [Double] = []
        var cngSelf: [Double] = []
        var cngServito: [Double] = []
        let lines = text.split(whereSeparator: \.isNewline)
        guard lines.count > 1 else { return (nil, nil, nil, nil) }
        for line in lines.dropFirst(2) {
            let cols = line.split(separator: "|", omittingEmptySubsequences: false).map(Substring.init)
            guard cols.count >= 4 else { continue }
            let fuelName = cols[1].trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard let parsed = parseMIMITRow(cols) else { continue }
            if fuelName == "benzina", (0.8...3.5).contains(parsed.price) {
                // Benzina/gasolio: solo self (come prima).
                guard parsed.isSelf else { continue }
                petrol.append(parsed.price)
            } else if fuelName == "gasolio" || fuelName.contains("gasolio"), (0.8...3.5).contains(parsed.price) {
                guard parsed.isSelf else { continue }
                diesel.append(parsed.price)
            } else if fuelName == "gpl" || fuelName.contains("gpl"), (0.4...2.0).contains(parsed.price) {
                // GPL/metano MIMIT spesso solo "servito": preferisci self, altrimenti servito.
                if parsed.isSelf { lpgSelf.append(parsed.price) } else { lpgServito.append(parsed.price) }
            } else if fuelName.contains("metano"), (0.6...3.0).contains(parsed.price) {
                if parsed.isSelf { cngSelf.append(parsed.price) } else { cngServito.append(parsed.price) }
            }
        }
        func median(_ values: [Double]) -> Double? {
            guard !values.isEmpty else { return nil }
            let sorted = values.sorted()
            return sorted[sorted.count / 2]
        }
        let lpg = median(lpgSelf) ?? median(lpgServito)
        let cng = median(cngSelf) ?? median(cngServito)
        return (median(petrol), median(diesel), lpg, cng)
    }

    private static func parseMIMITRow(_ cols: [Substring]) -> (price: Double, isSelf: Bool)? {
        guard cols.count >= 4 else { return nil }
        let priceRaw = cols[2].trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        let selfRaw = cols[3].trimmingCharacters(in: .whitespacesAndNewlines)
        guard let price = Double(priceRaw) else { return nil }
        return (price, selfRaw == "1")
    }

    /// Eurostat nrg_pc_204 — household IT, fascia 2500–4999 kWh (casa con EV), con tasse.
    private func fetchEurostatElectricityIT() async -> (price: Double, period: String)? {
        guard let url = URL(string: Defaults.eurostatElectricityURL) else { return nil }
        do {
            let (data, response) = try await session.data(from: url)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
                ErrorHandler.shared.recordSilently(
                    .serverError(statusCode),
                    context: .network
                )
                return nil
            }
            return try parseEurostatElectricity(data)
        } catch let urlError as URLError {
            ErrorHandler.shared.recordSilently(
                urlError.toAppError,
                context: .network
            )
            return nil
        } catch {
            ErrorHandler.shared.recordSilently(
                error,
                context: .network
            )
            return nil
        }
    }

    private func parseEurostatElectricity(_ data: Data) throws -> (price: Double, period: String)? {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let ids = root["id"] as? [String],
              let sizes = root["size"] as? [Int],
              let dimension = root["dimension"] as? [String: Any],
              let values = root["value"] as? [String: Any]
        else { return nil }

        var indexMaps: [String: [String: Int]] = [:]
        for dim in ids {
            guard let meta = dimension[dim] as? [String: Any],
                  let category = meta["category"] as? [String: Any],
                  let index = category["index"] as? [String: Int] else { return nil }
            indexMaps[dim] = index
        }

        guard let timeIndex = indexMaps["time"] else { return nil }
        let revTime = Dictionary(uniqueKeysWithValues: timeIndex.map { ($0.value, $0.key) })
        let timeOrder = revTime.keys.sorted()

        let target: [String: String] = [
            "freq": "S",
            "siec": "E7000",
            "nrg_cons": "KWH2500-4999",
            "unit": "KWH",
            "tax": "I_TAX",
            "currency": "EUR",
            "geo": "IT",
        ]

        for tPos in timeOrder.reversed() {
            var pos: [Int] = []
            var ok = true
            for dim in ids {
                if dim == "time" {
                    pos.append(tPos)
                    continue
                }
                guard let key = target[dim], let idx = indexMaps[dim]?[key] else {
                    ok = false
                    break
                }
                pos.append(idx)
            }
            guard ok else { continue }
            let flat = jsonStatFlatIndex(pos: pos, sizes: sizes)
            let period = revTime[tPos] ?? "\(tPos)"
            if let raw = values["\(flat)"] as? Double {
                return (raw, period)
            }
            if let num = values["\(flat)"] as? NSNumber {
                return (num.doubleValue, period)
            }
        }
        return nil
    }

    private func jsonStatFlatIndex(pos: [Int], sizes: [Int]) -> Int {
        var idx = 0
        var stride = 1
        for (p, s) in zip(pos.reversed(), sizes.reversed()) {
            idx += p * stride
            stride *= s
        }
        return idx
    }

    // MARK: - Cache / bundle

    private func persistCache(_ costs: OfficialEnergyCosts) {
        if let data = try? JSONEncoder().encode(costs) {
            defaults.set(data, forKey: Keys.cachedCosts)
            defaults.set(Date().timeIntervalSince1970, forKey: Keys.lastFetchAt)
        }
    }

    private func loadCache() -> OfficialEnergyCosts? {
        guard let data = defaults.data(forKey: Keys.cachedCosts) else { return nil }
        return try? JSONDecoder().decode(OfficialEnergyCosts.self, from: data)
    }

    private func loadBundled() -> OfficialEnergyCosts? {
        guard let url = Bundle.main.url(forResource: "official_energy_costs", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(OfficialEnergyCosts.self, from: data) else {
            return OfficialEnergyCosts(
                country: "IT",
                currency: "EUR",
                fuelPricePerLiter: 2.029,
                dieselPricePerLiter: 2.257,
                lpgPricePerLiter: 0.775,
                cngPricePerKg: 1.957,
                electricityPricePerKWh: 0.314,
                updatedAt: nil
            )
        }
        return decoded
    }
}
