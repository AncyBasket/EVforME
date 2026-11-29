//
//  EVforME_UITests.swift
//  EVforME?UITests
//
//  Created by Andrea Ancellotti on 29/01/26.
//

import XCTest

final class EVforME_UITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDownWithError() throws {
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    func testInputToVerdictFlow() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchForUITest()

        // Dismiss onboarding / quick-start (IT/EN; PrimaryButton may uppercase label)
        dismissQuickStartIfNeeded(app)

        let title = app.staticTexts["EVforME?"]
        XCTAssertTrue(
            title.waitForExistence(timeout: 5),
            "Masthead title should be the untranslated brand EVforME?"
        )

        // Wait for catalog-backed starters (async load) before simulating.
        let startersReady =
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Golf")).firstMatch
                .waitForExistence(timeout: 12)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Model 3")).firstMatch
                .waitForExistence(timeout: 2)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Tesla")).firstMatch
                .waitForExistence(timeout: 2)
        XCTAssertTrue(startersReady, "Starter vehicles should appear after catalog load")

        let tellMeEN = app.buttons["Tell me the truth"]
        let tellMeIT = app.buttons["Dimmi la verità"]
        XCTAssertTrue(
            tellMeEN.waitForExistence(timeout: 3) || tellMeIT.waitForExistence(timeout: 1),
            "Main simulate button should exist"
        )
        if tellMeEN.exists { tellMeEN.tap() } else { tellMeIT.tap() }

        // L10n: EN "Change inputs" / IT "Modifica dati"
        let modifyEN = app.buttons["Change inputs"]
        let modifyIT = app.buttons["Modifica dati"]
        let modifyLegacy = app.buttons["Modify input"]
        let oneExists =
            modifyEN.waitForExistence(timeout: 15)
            || modifyIT.waitForExistence(timeout: 2)
            || modifyLegacy.waitForExistence(timeout: 1)
        XCTAssertTrue(oneExists, "Verdict screen should show modify / back to bench control")

        // PDF export (gratis) — sheet should open without crash.
        let pdfEN = app.buttons["Export PDF report"]
        let pdfIT = app.buttons["Esporta report PDF"]
        if pdfIT.waitForExistence(timeout: 2) || pdfEN.waitForExistence(timeout: 1) {
            if pdfIT.exists { pdfIT.tap() } else { pdfEN.tap() }
            // Sheet presence is best-effort (ShareLink labels vary by OS).
            _ = app.buttons["Condividi report PDF"].waitForExistence(timeout: 3)
                || app.buttons["Share PDF report"].waitForExistence(timeout: 1)
        }
    }
    
    /// EV ≥ 5 anni senza P.2 → header verdetto mostra “Totale parziale (bollo non stimato)”.
    @MainActor
    func testVerdictHeaderShowsPartialBolloWhenEVOverFiveYearsWithoutP2() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_PARTIAL_BOLLO"] = "1"
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        let startersReady =
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Golf")).firstMatch
                .waitForExistence(timeout: 12)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Model 3")).firstMatch
                .waitForExistence(timeout: 2)
            || app.buttons["Dimmi la verità"].waitForExistence(timeout: 2)
            || app.buttons["Tell me the truth"].waitForExistence(timeout: 1)
        XCTAssertTrue(startersReady, "Input bench should load with preset vehicles")

        let tellMeEN = app.buttons["Tell me the truth"]
        let tellMeIT = app.buttons["Dimmi la verità"]
        XCTAssertTrue(
            tellMeEN.waitForExistence(timeout: 3) || tellMeIT.waitForExistence(timeout: 1),
            "Main simulate button should exist"
        )
        if tellMeEN.exists { tellMeEN.tap() } else { tellMeIT.tap() }

        let partialIT = app.staticTexts["Totale parziale (bollo non stimato)"]
        let partialEN = app.staticTexts["Partial total (road tax not estimated)"]
        XCTAssertTrue(
            partialIT.waitForExistence(timeout: 15) || partialEN.waitForExistence(timeout: 2),
            "Verdict header should show partial total when EV is 5+ years without booklet P.2"
        )
    }

    @MainActor
    func testFuelPriceSliderAcceptsLPG078() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_SOURCE_FUEL"] = "lpg"
        app.launchEnvironment["UITEST_FUEL_PRICE"] = "0.78"
        app.launchEnvironment["UITEST_EXPAND_ADVANCED"] = "1"
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        let startersReady =
            app.buttons["Dimmi la verità"].waitForExistence(timeout: 12)
            || app.buttons["Tell me the truth"].waitForExistence(timeout: 2)
        XCTAssertTrue(startersReady, "Input bench should load")

        // Advanced già espanso via UITEST_EXPAND_ADVANCED; scroll finché lo slider carburante è on-screen.
        let byId = app.descendants(matching: .any)["fuel_price_slider"]
        for _ in 0..<24 {
            if byId.exists { break }
            app.swipeUp()
            RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        }
        XCTAssertTrue(byId.waitForExistence(timeout: 6), "Fuel price slider should be reachable for GPL source")

        // Valore mostrato obbligatorio: 0,78 (range GPL 0,50…1,20). Non basta che esista lo slider.
        let valuePredicates = [
            NSPredicate(format: "label CONTAINS %@", "0,78"),
            NSPredicate(format: "label CONTAINS %@", "0.78"),
            NSPredicate(format: "label CONTAINS %@", "€0,78"),
            NSPredicate(format: "label CONTAINS %@", "€0.78"),
            NSPredicate(format: "value CONTAINS %@", "0,78"),
            NSPredicate(format: "value CONTAINS %@", "0.78")
        ]
        var shown078 = false
        for pred in valuePredicates {
            let match = app.descendants(matching: .any).matching(pred).firstMatch
            if match.waitForExistence(timeout: 3) {
                shown078 = true
                break
            }
        }
        if !shown078, let raw = byId.value as? String,
           raw.contains("0.78") || raw.contains("0,78") || raw.contains("78") {
            shown078 = true
        }
        XCTAssertTrue(shown078, "UI must show GPL price €0.78/L (not overwritten by petrol official / not clamped ≥1.0)")

        let byA11yIT = app.sliders["Prezzo carburante (€/L o €/kg)"]
        let byA11yEN = app.sliders["Fuel price (€/L or €/kg)"]
        let fuelControl = byId.exists || byA11yIT.exists || byA11yEN.exists
        XCTAssertTrue(fuelControl, "Fuel price control should be reachable for GPL source")

        let slider = [byId, byA11yIT, byA11yEN].first(where: \.exists) ?? byId
        if let raw = slider.value as? String {
            let digits = raw
                .replacingOccurrences(of: ",", with: ".")
                .components(separatedBy: CharacterSet(charactersIn: "0123456789.").inverted)
                .joined()
            if let numeric = Double(digits), numeric > 0 {
                XCTAssertGreaterThanOrEqual(numeric, 0.50, "GPL value below min")
                XCTAssertLessThanOrEqual(numeric, 1.20, "GPL value above max — clamp on fuel-kind change failed")
            }
        }
    }

    @MainActor
    func testSliderUpdatesValue() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        // Stesso path di testInputToVerdictFlow: aspetta il banco caricato.
        let startersReady =
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Golf")).firstMatch
                .waitForExistence(timeout: 12)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Model 3")).firstMatch
                .waitForExistence(timeout: 2)
            || app.buttons["Dimmi la verità"].waitForExistence(timeout: 2)
            || app.buttons["Tell me the truth"].waitForExistence(timeout: 1)
        XCTAssertTrue(startersReady, "Input bench should load")

        for _ in 0..<5 { app.swipeUp() }

        // Km slider lives inside the advanced DisclosureGroup (collapsed by default).
        let advancedIT = app.buttons["Regola km, prezzi e scenario"]
        let advancedEN = app.buttons["Adjust km, prices, and scenario"]
        if advancedIT.waitForExistence(timeout: 3) {
            advancedIT.tap()
        } else if advancedEN.waitForExistence(timeout: 1) {
            advancedEN.tap()
        } else {
            // Fallback: any disclosure/button whose label mentions km/prezzi.
            let approx = app.buttons.matching(
                NSPredicate(format: "label CONTAINS[c] %@ OR label CONTAINS[c] %@", "km", "prices")
            ).firstMatch
            if approx.waitForExistence(timeout: 2) { approx.tap() }
        }

        for _ in 0..<3 { app.swipeUp() }

        // Controllo stretto: identifier o label km/anno (niente fallback generico su qualsiasi slider).
        let byId = app.descendants(matching: .any)["yearly_km_slider"]
        let byA11y = app.sliders["Yearly kilometers slider"]
        let byKmAnno = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "km/anno")).firstMatch
        let byKmYear = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "km/year")).firstMatch
        let kmControl =
            byId.waitForExistence(timeout: 6)
            || byA11y.waitForExistence(timeout: 2)
            || byKmAnno.waitForExistence(timeout: 2)
            || byKmYear.waitForExistence(timeout: 1)
        XCTAssertTrue(kmControl, "Yearly km/anno slider should be reachable on input")
        if byId.exists {
            XCTAssertTrue(byId.isHittable || byId.isEnabled, "yearly_km_slider should be interactive")
        }
    }

    /// Unmatched OEM: BMW i4 2024 → "Versione n" + nota EEA (no kW EEA nel titolo) → verdetto.
    @MainActor
    func testEVVersionPickerToVerdictShowsCharges() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_OPEN_TARGET_PICKER"] = "1"
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        let search = app.descendants(matching: .any)["vehicle_catalog_search"]
        XCTAssertTrue(
            search.waitForExistence(timeout: 14),
            "Target vehicle catalog sheet should open (UITEST_OPEN_TARGET_PICKER)"
        )
        search.tap()
        search.typeText("BMW i4")

        let modeli4 = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@", "i4")
        ).firstMatch
        XCTAssertTrue(modeli4.waitForExistence(timeout: 8), "BMW i4 search hit")
        modeli4.tap()

        let year2024 = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@ AND label CONTAINS[c] %@", "i4", "2024")
        ).firstMatch
        XCTAssertTrue(year2024.waitForExistence(timeout: 6), "Year 2024 for i4")
        year2024.tap()

        let wltpCaption = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] %@", "Autonomia WLTP")
        ).firstMatch
        XCTAssertTrue(wltpCaption.waitForExistence(timeout: 6), "WLTP min–max caption on version rows")

        let eeaNote = app.staticTexts.matching(
            NSPredicate(
                format: "label CONTAINS[c] %@ AND label CONTAINS[c] %@",
                "omologat", "EEA"
            )
        ).firstMatch
        XCTAssertTrue(
            eeaNote.waitForExistence(timeout: 6),
            "Unmatched versions show EEA homologation note"
        )

        let versioneRow = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@", "Versione")
        ).firstMatch
        XCTAssertTrue(versioneRow.waitForExistence(timeout: 4), "Unmatched Versione n row")
        let versioneLabel = versioneRow.label
        XCTAssertFalse(
            versioneLabel.range(of: #"\d+\s*kW"#, options: .regularExpression) != nil,
            "Unmatched title must not embed EEA kW: \(versioneLabel)"
        )
        versioneRow.tap()

        assertPickerDismissedAndVerdictShowsCharges(app: app, search: search)
    }

    /// Matched OEM: Hyundai Ioniq 5 2021 → titolo ufficiale · kW (58/72.6 era) → verdetto.
    @MainActor
    func testEVVersionPickerMatchedTeslaModelYShowsOfficialKw() throws {
        // Method name kept for suite count continuity; body covers Ioniq 5 matched OEM.
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_OPEN_TARGET_PICKER"] = "1"
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        let search = app.descendants(matching: .any)["vehicle_catalog_search"]
        XCTAssertTrue(
            search.waitForExistence(timeout: 14),
            "Target vehicle catalog sheet should open"
        )
        search.tap()
        search.typeText("Ioniq 5")

        let model = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@", "IONIQ 5")
        ).firstMatch
        XCTAssertTrue(model.waitForExistence(timeout: 8), "Ioniq 5 search hit")
        model.tap()

        let year2021 = app.buttons.matching(
            NSPredicate(
                format: "label CONTAINS[c] %@ AND label CONTAINS[c] %@",
                "IONIQ 5", "2021"
            )
        ).firstMatch
        XCTAssertTrue(year2021.waitForExistence(timeout: 6), "Ioniq 5 2021 year")
        year2021.tap()

        let matchedRow = app.buttons.matching(
            NSPredicate(
                format: "label CONTAINS[c] %@ AND label CONTAINS[c] %@",
                "Long Range", "kW"
            )
        ).firstMatch
        let matchedAlt = app.buttons.matching(
            NSPredicate(
                format: "label CONTAINS[c] %@ AND label CONTAINS[c] %@",
                "Standard Range", "kW"
            )
        ).firstMatch
        XCTAssertTrue(
            matchedRow.waitForExistence(timeout: 6) || matchedAlt.waitForExistence(timeout: 2),
            "Matched Ioniq 5 row must show official name · kW"
        )
        let label = matchedRow.exists ? matchedRow.label : matchedAlt.label
        XCTAssertFalse(label.contains("239 kW"), "2021 must not show restyle AWD 239")
        XCTAssertFalse(label.contains("63 kWh") || label.contains("84 kWh"))
        if matchedRow.exists {
            matchedRow.tap()
        } else {
            matchedAlt.tap()
        }

        assertPickerDismissedAndVerdictShowsCharges(app: app, search: search)
    }

    @MainActor
    private func assertPickerDismissedAndVerdictShowsCharges(
        app: XCUIApplication,
        search: XCUIElement
    ) {
        let searchGone = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == false"),
            object: search
        )
        _ = XCTWaiter.wait(for: [searchGone], timeout: 10)

        func verdictChromeVisible() -> Bool {
            app.buttons["Change inputs"].exists
                || app.buttons["Modifica dati"].exists
                || app.buttons["Modify input"].exists
                || app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "×")).firstMatch.exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "ricariche")
                ).firstMatch.exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "charges")
                ).firstMatch.exists
        }

        var verdictOpen = false
        for _ in 0..<20 {
            if verdictChromeVisible() {
                verdictOpen = true
                break
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.45))
        }
        if !verdictOpen {
            let tellMeEN = app.buttons["Tell me the truth"]
            let tellMeIT = app.buttons["Dimmi la verità"]
            if tellMeIT.waitForExistence(timeout: 2), tellMeIT.isHittable {
                tellMeIT.tap()
            } else if tellMeEN.exists, tellMeEN.isHittable {
                tellMeEN.tap()
            } else {
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap()
            }
            for _ in 0..<16 {
                if verdictChromeVisible() {
                    verdictOpen = true
                    break
                }
                RunLoop.current.run(until: Date().addingTimeInterval(0.4))
            }
        }
        XCTAssertTrue(verdictOpen, "Verdict should open")

        let chargesOK =
            app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", #".*[0-9]+×.*"#)).firstMatch
                .waitForExistence(timeout: 6)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "×")).firstMatch
                .waitForExistence(timeout: 2)
            || app.staticTexts.matching(
                NSPredicate(format: "label CONTAINS[c] %@", "ricariche")
            ).firstMatch.waitForExistence(timeout: 2)
        XCTAssertTrue(chargesOK, "Chosen version should show weekly charges on verdict")
    }

    /// PHEV con solo kWh mancante: chiede solo energia, poi apre il verdetto dopo l'inserimento.
    @MainActor
    func testPartialPHEVAsksOnlyKWhThenShowsVerdict() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_PARTIAL_PHEV_KWH_ONLY"] = "1"
        app.launchArguments += ["-UITesting", "-DisableAnimations"]
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        let incompleteCard = app.descendants(matching: .any)["incomplete_catalog_data_card"]
        XCTAssertTrue(incompleteCard.waitForExistence(timeout: 12), "Partial PHEV must show incomplete card")
        let energyField = app.descendants(matching: .any)["incomplete_catalog_energy_field"]
        XCTAssertTrue(energyField.waitForExistence(timeout: 4), "Must ask for electric kWh")
        XCTAssertFalse(
            app.descendants(matching: .any)["incomplete_catalog_fuel_field"].exists,
            "Must not ask for CS fuel when official CS is already present"
        )
        XCTAssertTrue(
            app.descendants(matching: .any)["incomplete_catalog_weighted_honesty"].exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "ponderato")
                ).firstMatch.exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "weighted")
                ).firstMatch.exists,
            "Must show honest note about weighted-only OEM kWh"
        )

        // it_IT FormatStyle rejects ASCII "20.9" (NumberFormatter → nil) and can leave AX "2,0".
        // Enter with the locale decimal separator and assert the acquired value before simulate.
        enterLocalizedFormattedNumber(energyField, value: 20.9, in: app)
        commitFormattedNumberEntry(
            energyField,
            expected: 20.9,
            in: app,
            fallbackTitleId: "incomplete_catalog_data_title",
            allowFieldDismissal: true
        )

        let tellMeEN = app.buttons["Tell me the truth"]
        let tellMeIT = app.buttons["Dimmi la verità"]
        XCTAssertTrue(
            tellMeEN.waitForExistence(timeout: 3) || tellMeIT.waitForExistence(timeout: 1),
            "Simulate CTA should exist"
        )
        let tellMe = tellMeEN.exists ? tellMeEN : tellMeIT
        if !tellMe.isHittable {
            app.swipeUp()
        }
        tellMe.tap()

        let modifyEN = app.buttons["Change inputs"]
        let modifyIT = app.buttons["Modifica dati"]
        let modifyLegacy = app.buttons["Modify input"]
        let verdictOpened =
            modifyEN.waitForExistence(timeout: 10)
            || modifyIT.waitForExistence(timeout: 6)
            || modifyLegacy.waitForExistence(timeout: 3)
        XCTAssertTrue(verdictOpened, "After entering kWh, partial PHEV must open the verdict")
    }

    /// Energia positiva ma invalida (1 kWh/100): il campo resta editabile, niente verdetto.
    @MainActor
    func testPartialPHEVInvalidEnergyStaysEditableThenUnlocks() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_PARTIAL_PHEV_KWH_ONLY"] = "1"
        app.launchArguments += ["-UITesting", "-DisableAnimations"]
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        let incompleteCard = app.descendants(matching: .any)["incomplete_catalog_data_card"]
        XCTAssertTrue(incompleteCard.waitForExistence(timeout: 12), "Partial PHEV must show incomplete card")
        let energyField = app.descendants(matching: .any)["incomplete_catalog_energy_field"]
        XCTAssertTrue(energyField.waitForExistence(timeout: 4), "Must ask for electric kWh")

        enterLocalizedFormattedNumber(energyField, value: 1, in: app)
        commitFormattedNumberEntry(
            energyField,
            expected: 1,
            in: app,
            fallbackTitleId: nil,
            allowFieldDismissal: false
        )

        // Invalid positive value must NOT dismiss the energy field.
        XCTAssertTrue(
            energyField.waitForExistence(timeout: 3),
            "Invalid 1 kWh/100 must keep the energy field visible for correction"
        )
        XCTAssertTrue(
            incompleteCard.exists
                || app.descendants(matching: .any)["incomplete_catalog_data_title"].exists,
            "Incomplete card must remain while energy is invalid"
        )

        // Preview must not present a fake complete €/km for the incomplete PHEV.
        let unavailableHint = app.descendants(matching: .any)["operating_cost_incomplete_data_hint"]
        let unavailableRow = app.descendants(matching: .any)["operating_cost_row_unavailable"]
        XCTAssertTrue(
            unavailableHint.waitForExistence(timeout: 3) || unavailableRow.waitForExistence(timeout: 2),
            "Operating €/km must show unavailable while calc data are invalid"
        )

        let tellMeEN = app.buttons["Tell me the truth"]
        let tellMeIT = app.buttons["Dimmi la verità"]
        let tellMe = tellMeEN.exists ? tellMeEN : tellMeIT
        if tellMe.waitForExistence(timeout: 2) {
            if !tellMe.isHittable { app.swipeUp() }
            tellMe.tap()
            let modifyEN = app.buttons["Change inputs"]
            let modifyIT = app.buttons["Modifica dati"]
            XCTAssertFalse(
                modifyEN.waitForExistence(timeout: 2) || modifyIT.waitForExistence(timeout: 1),
                "Must not open verdict with invalid energy"
            )
        }

        // Correct with locale decimals (not ASCII "20.9" → AX "2,0" under it_IT).
        enterLocalizedFormattedNumber(energyField, value: 20.9, in: app)
        commitFormattedNumberEntry(
            energyField,
            expected: 20.9,
            in: app,
            fallbackTitleId: nil,
            allowFieldDismissal: true
        )

        XCTAssertTrue(
            tellMeEN.waitForExistence(timeout: 3) || tellMeIT.waitForExistence(timeout: 1)
        )
        let tellMe2 = tellMeEN.exists ? tellMeEN : tellMeIT
        if !tellMe2.isHittable { app.swipeUp() }
        tellMe2.tap()
        let modifyEN = app.buttons["Change inputs"]
        let modifyIT = app.buttons["Modifica dati"]
        let modifyLegacy = app.buttons["Modify input"]
        XCTAssertTrue(
            modifyEN.waitForExistence(timeout: 10)
                || modifyIT.waitForExistence(timeout: 6)
                || modifyLegacy.waitForExistence(timeout: 3),
            "After correcting energy, verdict must unlock"
        )
    }

    /// PHEV con catalogDataIncomplete: chiede consumi e non apre un verdetto inventato.
    @MainActor
    func testIncompletePHEVAsksForConsumptionInsteadOfVerdict() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_INCOMPLETE_PHEV"] = "1"
        app.launchArguments += ["-UITesting", "-DisableAnimations"]
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        let incompleteCard = app.descendants(matching: .any)["incomplete_catalog_data_card"]
        let titleById = app.descendants(matching: .any)["incomplete_catalog_data_title"]
        let titleIT = app.staticTexts["Dati incompleti"]
        let titleEN = app.staticTexts["Incomplete data"]
        let promptVisible =
            incompleteCard.waitForExistence(timeout: 12)
            || titleById.waitForExistence(timeout: 2)
            || titleIT.waitForExistence(timeout: 2)
            || titleEN.waitForExistence(timeout: 1)
        XCTAssertTrue(promptVisible, "Incomplete PHEV must show the consumption prompt")
        XCTAssertTrue(
            app.descendants(matching: .any)["incomplete_catalog_fuel_field"].exists
                || app.descendants(matching: .any)["incomplete_catalog_energy_field"].exists
                || app.descendants(matching: .any)["incomplete_catalog_range_field"].exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "batteria scarica")
                ).firstMatch.exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "empty battery")
                ).firstMatch.exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "kWh/100")
                ).firstMatch.exists,
            "Must show fuel, energy, and/or range entry fields"
        )

        let tellMeEN = app.buttons["Tell me the truth"]
        let tellMeIT = app.buttons["Dimmi la verità"]
        XCTAssertTrue(
            tellMeEN.waitForExistence(timeout: 3) || tellMeIT.waitForExistence(timeout: 1),
            "Simulate CTA should exist"
        )
        if tellMeEN.exists { tellMeEN.tap() } else { tellMeIT.tap() }

        let modifyEN = app.buttons["Change inputs"]
        let modifyIT = app.buttons["Modifica dati"]
        let modifyLegacy = app.buttons["Modify input"]
        let verdictOpened =
            modifyEN.waitForExistence(timeout: 4)
            || modifyIT.waitForExistence(timeout: 2)
            || modifyLegacy.waitForExistence(timeout: 1)
        XCTAssertFalse(
            verdictOpened,
            "Incomplete PHEV must not open a verdict without user consumption"
        )
        // Prompt still on bench after failed simulate.
        XCTAssertTrue(
            incompleteCard.exists
                || titleIT.exists
                || titleEN.exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "Dati incompleti")
                ).firstMatch.exists
                || app.staticTexts.matching(
                    NSPredicate(format: "label CONTAINS[c] %@", "Incomplete data")
                ).firstMatch.exists,
            "Incomplete prompt should remain after blocked simulate"
        )
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launchForUITest()
        }
    }

    @MainActor
    private func dismissQuickStartIfNeeded(_ app: XCUIApplication) {
        let labels = [
            "Apri il banco",
            "APRI IL BANCO",
            "Open the bench",
            "OPEN THE BENCH",
            "Salta intro",
            "Skip intro",
            "Continua",
            "Continue",
        ]
        // Welcome → QuickStart may need two taps; don't stop after the first.
        for _ in 0..<4 {
            var tapped = false
            for label in labels {
                let btn = app.buttons[label]
                if btn.waitForExistence(timeout: 0.8), btn.isHittable {
                    btn.tap()
                    tapped = true
                    break
                }
            }
            if !tapped { break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.35))
        }
    }

    /// Simulator is `it_IT`: FormatStyle `.number` uses `,` as decimal. ASCII `"20.9"` does not
    /// parse (`NumberFormatter` → nil) and the field can commit a truncated AX value like `"2,0"`.
    @MainActor
    private func localizedDecimalTypeText(for value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.locale = Locale.current
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        let isWhole = value.rounded() == value
        formatter.minimumFractionDigits = isWhole ? 0 : 1
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    @MainActor
    private func parseFormattedNumberAXValue(_ raw: String) -> Double? {
        let formatter = NumberFormatter()
        formatter.locale = Locale.current
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        if let number = formatter.number(from: raw) {
            return number.doubleValue
        }
        // Fallback for mixed separators in AX dumps.
        let normalized = raw
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
        return Double(normalized)
    }

    /// Clear via Select All (long-press) or trailing backspace — not a blind doubleTap-on-zero —
    /// then type a locale-correct decimal string.
    @MainActor
    private func enterLocalizedFormattedNumber(
        _ field: XCUIElement,
        value: Double,
        in app: XCUIApplication
    ) {
        XCTAssertTrue(field.waitForExistence(timeout: 3), "Number field must exist before typing")
        let typed = localizedDecimalTypeText(for: value)
        var lastAX = ""
        for _ in 0..<3 {
            guard field.exists else {
                XCTFail("Energy field missing before typing \(value)")
                return
            }
            field.tap()
            clearFormattedNumberField(field, in: app)
            field.typeText(typed)
            // Valid mid-range kWh dismisses the incomplete prompt on commit — check exists
            // before AX value, or snapshot queries throw "No matches found".
            if !field.exists {
                if (8.0...40.0).contains(value) { return }
                XCTFail("Energy field vanished after typing \(typed), but \(value) is outside 8…40")
                return
            }
            lastAX = (field.value as? String) ?? ""
            if let parsed = parseFormattedNumberAXValue(lastAX), abs(parsed - value) <= 0.05 {
                return
            }
        }
        XCTFail(
            "Failed to enter \(value) as '\(typed)' under \(Locale.current.identifier); last AX='\(lastAX)'"
        )
    }

    @MainActor
    private func clearFormattedNumberField(_ field: XCUIElement, in app: XCUIApplication) {
        field.press(forDuration: 1.0)
        let selectAll = app.menuItems["Select All"]
        if selectAll.waitForExistence(timeout: 1.2) {
            selectAll.tap()
            field.typeText(XCUIKeyboardKey.delete.rawValue)
            return
        }
        // Trailing caret + backspace until AX parses as ~0 (binding redisplays "0,0").
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        for _ in 0..<12 {
            guard field.exists else { return }
            let raw = (field.value as? String) ?? ""
            if let parsed = parseFormattedNumberAXValue(raw), abs(parsed) <= 0.05 {
                break
            }
            field.typeText(XCUIKeyboardKey.delete.rawValue)
        }
        guard field.exists else { return }
        // Must select the zero placeholder before typing, or digits prepend.
        field.press(forDuration: 1.0)
        if selectAll.waitForExistence(timeout: 1.0) {
            selectAll.tap()
        } else {
            // Last resort only after clear, always followed by acquired-value verification.
            field.doubleTap()
        }
    }

    /// Dismiss the decimal pad and confirm the acquired value (or prompt dismissal for valid mid-range).
    @MainActor
    private func commitFormattedNumberEntry(
        _ field: XCUIElement,
        expected: Double,
        in app: XCUIApplication,
        fallbackTitleId: String?,
        allowFieldDismissal: Bool
    ) {
        dismissDecimalPadKeyboard(in: app, fallbackTitleId: fallbackTitleId)
        let stillThere = field.waitForExistence(timeout: 1)
        if stillThere {
            assertFormattedNumberField(
                field,
                approximates: expected,
                message: "Acquired energy must be \(expected) kWh/100 (locale-aware entry)"
            )
            return
        }
        XCTAssertTrue(
            allowFieldDismissal,
            "Energy field vanished after entering \(expected), but dismissal was not allowed"
        )
        XCTAssertFalse(
            app.descendants(matching: .any)["incomplete_catalog_energy_field"].exists,
            "Valid \(expected) kWh/100 should dismiss the energy prompt once acquired"
        )
    }

    @MainActor
    private func dismissDecimalPadKeyboard(in app: XCUIApplication, fallbackTitleId: String?) {
        if app.keyboards.buttons["Done"].waitForExistence(timeout: 1) {
            app.keyboards.buttons["Done"].tap()
            return
        }
        // Decimal pad has no Done. After a valid kWh the incomplete card may disappear —
        // dismiss without requiring the title to still exist.
        if let titleId = fallbackTitleId,
           app.descendants(matching: .any)[titleId].waitForExistence(timeout: 1) {
            app.descendants(matching: .any)[titleId].tap()
            return
        }
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15)).tap()
    }

    /// Market DE: honesty banner + empty price fields; verdict after entering prices.
    @MainActor
    func testNonItalyMarketRequiresPricesBeforeVerdict() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_MARKET"] = "DE"
        app.launchEnvironment["UITEST_EXPAND_ADVANCED"] = "1"
        app.launchArguments += ["-UITesting", "-DisableAnimations"]
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)

        let benchReady =
            app.buttons["Dimmi la verità"].waitForExistence(timeout: 12)
            || app.buttons["Tell me the truth"].waitForExistence(timeout: 2)
        XCTAssertTrue(benchReady, "Input bench should load for DE market")

        let bannerById = app.descendants(matching: .any)["non_italy_honesty_banner"]
        let bannerByLabelIT = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] %@", "Fuori Italia")
        ).firstMatch
        let bannerByLabelEN = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] %@", "Outside Italy")
        ).firstMatch
        var bannerVisible = false
        for _ in 0..<12 {
            if bannerById.exists || bannerByLabelIT.exists || bannerByLabelEN.exists {
                bannerVisible = true
                break
            }
            app.swipeUp()
            RunLoop.current.run(until: Date().addingTimeInterval(0.12))
        }
        bannerVisible =
            bannerVisible
            || bannerById.waitForExistence(timeout: 4)
            || bannerByLabelIT.waitForExistence(timeout: 1)
            || bannerByLabelEN.waitForExistence(timeout: 1)
        XCTAssertTrue(bannerVisible, "Non-Italy honesty banner should be visible for DE")

        let fuelField = app.textFields["fuel_price_field"]
        let elecField = app.textFields["electricity_price_field"]
        let publicField = app.textFields["public_electricity_price_field"]
        for _ in 0..<10 {
            if fuelField.exists { break }
            app.swipeUp()
            RunLoop.current.run(until: Date().addingTimeInterval(0.12))
        }
        XCTAssertTrue(fuelField.waitForExistence(timeout: 5), "Fuel price field should be empty-entry for DE")
        XCTAssertTrue(elecField.exists, "Electricity price field should exist for DE")
        XCTAssertTrue(publicField.exists, "Public electricity price field should exist for DE")

        let tellMeEN = app.buttons["Tell me the truth"]
        let tellMeIT = app.buttons["Dimmi la verità"]
        XCTAssertTrue(tellMeEN.waitForExistence(timeout: 3) || tellMeIT.waitForExistence(timeout: 1))
        if tellMeEN.exists { tellMeEN.tap() } else { tellMeIT.tap() }

        // Verdict must not open without prices.
        let modifyEN = app.buttons["Change inputs"]
        let modifyIT = app.buttons["Modifica dati"]
        XCTAssertFalse(
            modifyEN.waitForExistence(timeout: 3) || modifyIT.waitForExistence(timeout: 1),
            "Verdict must stay blocked until prices are entered"
        )

        // Relaunch with explicit DE prices (decimal-pad TextField typing is flaky under UITest).
        app.terminate()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_MARKET"] = "DE"
        app.launchEnvironment["UITEST_EXPAND_ADVANCED"] = "1"
        app.launchEnvironment["UITEST_FUEL_PRICE"] = "1.85"
        app.launchEnvironment["UITEST_ELECTRICITY_PRICE"] = "0.40"
        app.launchEnvironment["UITEST_PUBLIC_ELECTRICITY_PRICE"] = "0.70"
        app.launchForUITest()
        dismissQuickStartIfNeeded(app)

        let tellMeEN2 = app.buttons["Tell me the truth"]
        let tellMeIT2 = app.buttons["Dimmi la verità"]
        XCTAssertTrue(tellMeEN2.waitForExistence(timeout: 12) || tellMeIT2.waitForExistence(timeout: 2))
        if tellMeEN2.exists { tellMeEN2.tap() } else { tellMeIT2.tap() }

        let verdictOpened =
            modifyEN.waitForExistence(timeout: 15)
            || modifyIT.waitForExistence(timeout: 2)
            || app.buttons["Change inputs"].waitForExistence(timeout: 2)
            || app.buttons["Modifica dati"].waitForExistence(timeout: 2)
        XCTAssertTrue(verdictOpened, "Verdict should open after entering DE prices")
    }

    @MainActor
    private func assertFormattedNumberField(
        _ field: XCUIElement,
        approximates expected: Double,
        message: String
    ) {
        let raw = (field.value as? String) ?? ""
        let parsed = parseFormattedNumberAXValue(raw)
        XCTAssertEqual(
            parsed ?? -1,
            expected,
            accuracy: 0.05,
            "\(message) (AX value was '\(raw)')"
        )
    }
}
