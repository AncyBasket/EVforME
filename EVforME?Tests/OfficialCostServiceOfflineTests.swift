//
//  OfficialCostServiceOfflineTests.swift
//  EVforME?Tests
//

import XCTest
@testable import EVforME_

/// Stub: sempre offline o HTTP 500 (nessuna rete vera).
final class OfflineURLProtocol: URLProtocol {
    enum Mode {
        case offline
        case server500
    }

    static var mode: Mode = .offline

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        switch Self.mode {
        case .offline:
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
        case .server500:
            let response = HTTPURLResponse(
                url: request.url ?? URL(string: "https://example.invalid")!,
                statusCode: 500,
                httpVersion: "HTTP/1.1",
                headerFields: nil
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data())
            client?.urlProtocolDidFinishLoading(self)
        }
    }

    override func stopLoading() {}
}

final class OfficialCostServiceOfflineTests: XCTestCase {

    private var suiteName: String!
    private var defaults: UserDefaults!
    private var service: OfficialCostService!

    override func setUp() {
        super.setUp()
        suiteName = "evforme.officialCosts.offlineTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        OfflineURLProtocol.mode = .offline
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [OfflineURLProtocol.self]
        config.waitsForConnectivity = false
        config.timeoutIntervalForRequest = 2
        config.timeoutIntervalForResource = 3
        let session = URLSession(configuration: config)
        service = OfficialCostService(
            session: session,
            defaults: defaults,
            allowNetworkUnderXCTest: true
        )
        ErrorHandler.shared.clearRecentErrorsForTesting()
    }

    override func tearDown() {
        if let suiteName {
            defaults?.removePersistentDomain(forName: suiteName)
        }
        OfflineURLProtocol.mode = .offline
        ErrorHandler.shared.clearRecentErrorsForTesting()
        service = nil
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    func testOffline_FallsBackToBundle_NoAlert() async {
        let noAlert = XCTNSNotificationExpectation(name: .errorOccurred)
        noAlert.isInverted = true

        let costs = await service.fetchLatest()

        XCTAssertNotNil(costs)
        // Bundle ufficiale in app (non la cache del simulatore su OfficialCostService.shared).
        XCTAssertEqual(costs?.updatedAt, "2026-10-19T00:00:00+00:00")
        if case .bundle(let updatedAt) = service.lastOrigin {
            XCTAssertEqual(updatedAt, "2026-10-19T00:00:00+00:00")
        } else {
            XCTFail("Expected .bundle, got \(service.lastOrigin)")
        }

        await fulfillment(of: [noAlert], timeout: 2)
        let recent = ErrorHandler.shared.recentErrorsForTesting()
        XCTAssertTrue(recent.contains { $0.context == .network }, "Expected silent network log: \(recent)")
    }

    func testOffline_PrefersCacheWhenPresent_NoAlert() async throws {
        let cached = OfficialEnergyCosts(
            country: "IT",
            currency: "EUR",
            fuelPricePerLiter: 2.1,
            dieselPricePerLiter: 2.3,
            lpgPricePerLiter: 0.8,
            cngPricePerKg: 2.0,
            electricityPricePerKWh: 0.32,
            updatedAt: "2026-11-01T00:00:00+00:00",
            electricityPeriod: "2026-S1"
        )
        let data = try JSONEncoder().encode(cached)
        defaults.set(data, forKey: "evforme.officialCosts.cached.v2")

        let noAlert = XCTNSNotificationExpectation(name: .errorOccurred)
        noAlert.isInverted = true

        let fetched = await service.fetchLatest()
        let costs = try XCTUnwrap(fetched)
        XCTAssertEqual(costs.updatedAt, "2026-11-01T00:00:00+00:00")
        XCTAssertEqual(costs.fuelPricePerLiter, 2.1, accuracy: 0.001)
        if case .cache(let updatedAt) = service.lastOrigin {
            XCTAssertEqual(updatedAt, "2026-11-01T00:00:00+00:00")
        } else {
            XCTFail("Expected .cache, got \(service.lastOrigin)")
        }

        await fulfillment(of: [noAlert], timeout: 2)
    }

    func testServer500_NoAlert() async {
        OfflineURLProtocol.mode = .server500
        let noAlert = XCTNSNotificationExpectation(name: .errorOccurred)
        noAlert.isInverted = true

        let costs = await service.fetchLatest()
        XCTAssertNotNil(costs)
        if case .bundle = service.lastOrigin {
            // ok — no cache, fallback bundle
        } else if case .cache = service.lastOrigin {
            // ok if suite somehow had cache
        } else {
            XCTFail("Expected cache/bundle after 500, got \(service.lastOrigin)")
        }

        await fulfillment(of: [noAlert], timeout: 2)
        let recent = ErrorHandler.shared.recentErrorsForTesting()
        XCTAssertTrue(recent.contains { $0.context == .network })
    }

    func testRecordSilently_DoesNotPost() async {
        let noAlert = XCTNSNotificationExpectation(name: .errorOccurred)
        noAlert.isInverted = true
        ErrorHandler.shared.recordSilently(AppError.networkUnavailable, context: .network)
        await fulfillment(of: [noAlert], timeout: 2)
        XCTAssertFalse(ErrorHandler.shared.recentErrorsForTesting().isEmpty)
    }

    func testHandleAppError_StillPosts() async {
        let posted = XCTNSNotificationExpectation(name: .errorOccurred)
        posted.assertForOverFulfill = false
        ErrorHandler.shared.handleAppError(.catalogLoadFailed, context: .catalog)
        await fulfillment(of: [posted], timeout: 2)
    }

    func testFreshnessLabel_AsOfBundleDate_NoErrorWording() {
        let label = OfficialCostService.freshnessLabel(
            for: .bundle(updatedAt: "2026-10-19T00:00:00+00:00")
        )
        let formatted = try! XCTUnwrap(
            OfficialCostService.formatUpdatedAtForDisplay("2026-10-19T00:00:00+00:00")
        )
        XCTAssertTrue(label.contains(formatted), label)
        let lower = label.lowercased()
        XCTAssertFalse(lower.contains("errore"))
        XCTAssertFalse(lower.contains("error"))
    }
}
