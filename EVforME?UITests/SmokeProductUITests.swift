//
//  SmokeProductUITests.swift
//  EVforME?UITests
//
//  Smoke 1.1 + 1.2 + 1.3 — screenshots su disco (repo docs/smoke/shots).
//

import XCTest
import ImageIO
import CoreGraphics
import Darwin

final class SmokeProductUITests: XCTestCase {
    private var shotsDir: URL!

    override func setUpWithError() throws {
        continueAfterFailure = false
        // Suite lunga (verdetto + kit + mappe): evita kill del runner su sim lento.
        executionTimeAllowance = 600
        XCUIDevice.shared.orientation = .portrait
        let fromEnv = ProcessInfo.processInfo.environment["SMOKE_SHOTS_DIR"]
        if let fromEnv, !fromEnv.isEmpty {
            shotsDir = URL(fileURLWithPath: fromEnv, isDirectory: true)
        } else {
            shotsDir = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("docs/smoke/shots", isDirectory: true)
        }
        try FileManager.default.createDirectory(at: shotsDir, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        XCUIDevice.shared.orientation = .portrait
    }

    @MainActor
    func testSmokeRetentionKitItaliaChargers() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchArguments += ["-UITesting", "-DisableAnimations"]
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)
        dismissSystemAlertsIfNeeded(app)
        saveShot(app, name: "01_workshop_cold")

        _ = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Golf")).firstMatch
            .waitForExistence(timeout: 12)

        let tellMe = firstExistingButton(app, labels: ["Dimmi la verità", "Tell me the truth"])
        XCTAssertNotNil(tellMe, "Simulate CTA")
        tellMe?.tap()

        // 1.1 optional notification prompt — must not block
        dismissSystemAlertsIfNeeded(app)

        let modify = firstExistingButton(
            app,
            labels: ["Modifica dati", "Change inputs", "Modify input"],
            timeout: 20
        )
        XCTAssertNotNil(modify, "Verdict should open")
        saveShot(app, name: "02_verdict_open")

        // Come calcoliamo + prominent chargers on verdict (both visible in one portrait shot)
        let howCalc = firstExistingStatic(
            app,
            labels: ["Come calcoliamo", "How we calculate"],
            timeout: 6
        )
        XCTAssertNotNil(howCalc, "How we calculate entry on verdict")
        let chargersLabel = firstExistingStatic(
            app,
            labels: [
                "Colonnine vicino a te",
                "Chargers near you",
                "Senza wallbox, valuta colonnine pubbliche vicino a te",
                "No wallbox? Check public chargers near you",
            ],
            timeout: 3
        )
        let chargersOnVerdict =
            app.descendants(matching: .any)["verdict_chargers_entry"].waitForExistence(timeout: 2)
            || chargersLabel != nil
        XCTAssertTrue(chargersOnVerdict, "Prominent chargers entry on verdict")
        // Ensure both entry titles are on-screen before the dedicated smoke shot.
        if howCalc?.isHittable != true || chargersLabel?.isHittable != true {
            scrollDown(app, times: 1)
        }
        saveShot(app, name: "02a_verdict_trust_entries")
        howCalc?.tap()
        let howCalcReady =
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Come calcoliamo")).firstMatch
                .waitForExistence(timeout: 6)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "How we calculate")).firstMatch
                .waitForExistence(timeout: 3)
            || app.descendants(matching: .any)["how_we_calculate_intro"].waitForExistence(timeout: 4)
        XCTAssertTrue(howCalcReady, "How we calculate sheet should open")
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        saveShot(app, name: "02b_how_we_calculate")
        firstExistingButton(app, labels: ["Fatto", "Close", "Done"], timeout: 4)?.tap()
        XCTAssertNotNil(
            firstExistingButton(app, labels: ["Modifica dati", "Change inputs", "Modify input"], timeout: 8),
            "Back on verdict after how-we-calculate"
        )

        // 1.2 — expand costs for kit Italia rows
        let costs = firstExistingStatic(
            app,
            labels: ["Approfondisci i costi", "Deep dive into costs", "Explore costs"]
        )
        costs?.tap()
        RunLoop.current.run(until: Date().addingTimeInterval(1.0))
        scrollDown(app, times: 2)
        saveShot(app, name: "03_verdict_kit_italia")

        // Close verdict via accessibility label on X
        if let close = firstExistingButton(app, labels: ["Chiudi esito", "Close result"], timeout: 3) {
            close.tap()
        } else if let modifyBtn = firstExistingButton(app, labels: ["Modifica dati", "Change inputs"]) {
            modifyBtn.tap()
        }
        dismissSystemAlertsIfNeeded(app)

        // Wait until workshop CTA is hittable (sheet fully dismissed)
        let workshopCTA = firstExistingButton(app, labels: ["Dimmi la verità", "Tell me the truth"], timeout: 10)
        XCTAssertNotNil(workshopCTA)
        XCTAssertTrue(workshopCTA?.isHittable == true, "Workshop should be interactive after dismiss")

        let lastTitle = app.staticTexts["Ultimo confronto"]
        let lastTitleEN = app.staticTexts["Last comparison"]
        let lastCardVisible =
            (lastTitle.waitForExistence(timeout: 6) && lastTitle.isHittable)
            || (lastTitleEN.waitForExistence(timeout: 2) && lastTitleEN.isHittable)
        XCTAssertTrue(lastCardVisible, "Last comparison card after first verdict")
        saveShot(app, name: "04_last_comparison_card")

        let recalculate = firstExistingButton(
            app,
            labels: [
                "Ricalcola con dati di oggi",
                "Recalculate with today’s data",
                "Recalculate with today's data",
            ]
        )
        XCTAssertNotNil(recalculate, "Recalculate action")
        recalculate?.tap()
        dismissSystemAlertsIfNeeded(app)
        let verdictReopened =
            firstExistingButton(app, labels: ["Modifica dati", "Change inputs"], timeout: 18) != nil
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "verdetto")).firstMatch
                .waitForExistence(timeout: 4)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "verdict")).firstMatch
                .waitForExistence(timeout: 2)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "break-even")).firstMatch
                .waitForExistence(timeout: 2)
        XCTAssertTrue(verdictReopened, "Recalculate should reopen verdict")
        saveShot(app, name: "05_verdict_recalculated")

        let close2 = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Chiudi")).firstMatch
        if close2.waitForExistence(timeout: 2) {
            close2.tap()
        } else {
            firstExistingButton(app, labels: ["Modifica dati", "Change inputs"])?.tap()
        }

        XCTAssertTrue(
            firstExistingButton(app, labels: ["Dimmi la verità", "Tell me the truth"], timeout: 8) != nil
        )

        let restore = firstExistingButton(
            app,
            labels: ["Ripristina nel form", "Restore into form"],
            timeout: 5
        )
        XCTAssertNotNil(restore)
        restore?.tap()

        let reopen = firstExistingButton(app, labels: ["Riapri verdetto", "Reopen verdict"], timeout: 5)
        XCTAssertNotNil(reopen)
        reopen?.tap()
        dismissSystemAlertsIfNeeded(app)
        XCTAssertNotNil(
            firstExistingButton(app, labels: ["Modifica dati", "Change inputs"], timeout: 12)
        )
        let close3 = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Chiudi")).firstMatch
        if close3.waitForExistence(timeout: 2) {
            close3.tap()
        } else {
            firstExistingButton(app, labels: ["Modifica dati", "Change inputs"])?.tap()
        }

        // Guides
        if let guidesTab = firstExistingButton(app, labels: ["Letture", "Guides", "Readings"], timeout: 5) {
            guidesTab.tap()
        }
        let howCalcGuides = app.staticTexts["Come calcoliamo"].waitForExistence(timeout: 5)
            || app.staticTexts["How we calculate"].waitForExistence(timeout: 2)
        XCTAssertTrue(howCalcGuides, "How we calculate entry on Guides")
        let chargingEntry = app.staticTexts["Colonnine vicino a te"].waitForExistence(timeout: 5)
            || app.staticTexts["Chargers near you"].waitForExistence(timeout: 2)
        XCTAssertTrue(chargingEntry, "1.3 entry on Guides")
        saveShot(app, name: "06_guides_hub")

        let bollo = app.staticTexts["Bollo ed esenzioni EV (orientativo)"]
        let roadTax = app.staticTexts["Road tax & EV exemptions (indicative)"]
        XCTAssertTrue(
            bollo.waitForExistence(timeout: 5) || roadTax.waitForExistence(timeout: 2),
            "Guides must list bollo article"
        )
        if bollo.exists { bollo.tap() } else { roadTax.tap() }
        // Wait until article content is on screen (not still the hub).
        let bolloBody =
            app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "esenzion")).firstMatch
                .waitForExistence(timeout: 6)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "exemption")).firstMatch
                .waitForExistence(timeout: 3)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "bollo")).firstMatch
                .waitForExistence(timeout: 3)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "road tax")).firstMatch
                .waitForExistence(timeout: 2)
        XCTAssertTrue(bolloBody, "Bollo guide detail should open")
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))
        saveShot(app, name: "07_guides_bollo")
        firstExistingButton(app, labels: ["Fatto", "Close", "Done"], timeout: 4)?.tap()

        // Map city shot is owned by testSmokeChargingMapCityOnly (avoids overwriting with hub/bollo).
        // Here only open map if the sheet appears; then always return to workshop for 09.
        if let guidesTab = firstExistingButton(app, labels: ["Letture", "Guides", "Readings"], timeout: 3) {
            guidesTab.tap()
        }
        let entryTitle = app.staticTexts["Colonnine vicino a te"].exists
            ? app.staticTexts["Colonnine vicino a te"]
            : app.staticTexts["Chargers near you"]
        if entryTitle.waitForExistence(timeout: 5) {
            entryTitle.tap()
            dismissSystemAlertsIfNeeded(app)
            RunLoop.current.run(until: Date().addingTimeInterval(1.2))
            dismissSystemAlertsIfNeeded(app)
            let mapReady =
                app.navigationBars["Colonnine vicine"].waitForExistence(timeout: 8)
                || app.navigationBars["Nearby chargers"].waitForExistence(timeout: 3)
                || app.descendants(matching: .any)["charging_map_mode_picker"].waitForExistence(timeout: 4)
                || app.buttons["Apri in Mappe"].waitForExistence(timeout: 3)
                || app.buttons["Open in Maps"].waitForExistence(timeout: 2)
                || app.maps.firstMatch.waitForExistence(timeout: 3)
            if mapReady {
                dismissSystemAlertsIfNeeded(app)
                firstExistingButton(app, labels: ["Fatto", "Close", "Done"], timeout: 4)?.tap()
            }
        }

        // Shot 09 is captured in testSmokeChargingMapCityOnly (reliable path back to workshop).
    }

    @MainActor
    private func activateChargingMapCityMode(_ app: XCUIApplication) {
        if app.textFields["charging_map_city_field"].exists { return }
        let labels = ["Cerca per città", "Search by city"]
        for label in labels {
            let btn = app.buttons[label]
            if btn.waitForExistence(timeout: 1.5), btn.isHittable {
                btn.tap()
                return
            }
            let seg = app.segmentedControls.buttons[label]
            if seg.waitForExistence(timeout: 0.8), seg.isHittable {
                seg.tap()
                return
            }
        }
        // SwiftUI segmented control: city is index 1.
        let segmented = app.segmentedControls.firstMatch
        if segmented.waitForExistence(timeout: 2), segmented.buttons.count >= 2 {
            let citySeg = segmented.buttons.element(boundBy: 1)
            if citySeg.exists {
                if citySeg.isHittable {
                    citySeg.tap()
                } else {
                    citySeg.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
                }
                return
            }
        }
        let picker = app.descendants(matching: .any)["charging_map_mode_picker"]
        if picker.waitForExistence(timeout: 3) {
            let city = picker.buttons.matching(
                NSPredicate(format: "label CONTAINS[c] %@ OR label CONTAINS[c] %@", "città", "city")
            ).firstMatch
            if city.exists, city.isHittable {
                city.tap()
                return
            }
            // City is usually the second segment — tap right half twice if needed.
            picker.coordinate(withNormalizedOffset: CGVector(dx: 0.78, dy: 0.5)).tap()
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
            if !app.textFields["charging_map_city_field"].exists {
                picker.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).tap()
            }
        }
    }

    @MainActor
    func testSmokeChargingMapCityOnly() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchEnvironment["UITEST_OPEN_CHARGING_MAP"] = "1"
        app.launchForUITest()
        dismissQuickStartIfNeeded(app)
        dismissSystemAlertsIfNeeded(app)

        if let guidesTab = firstExistingButton(app, labels: ["Letture", "Guides", "Readings"], timeout: 8) {
            guidesTab.tap()
        }

        func openChargingMapEntry() {
            let byId = app.descendants(matching: .any)["guides_charging_map_entry"]
            if byId.waitForExistence(timeout: 4), byId.isHittable {
                byId.tap()
                return
            }
            let entry = app.staticTexts["Colonnine vicino a te"]
            let entryEN = app.staticTexts["Chargers near you"]
            if entry.waitForExistence(timeout: 2) {
                entry.tap()
            } else if entryEN.waitForExistence(timeout: 1) {
                entryEN.tap()
            } else if byId.exists {
                byId.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
            }
        }

        // UITEST_OPEN_CHARGING_MAP opens the sheet when Guides appears; entry tap is backup.
        var sheetOpen = false
        for attempt in 0..<10 {
            dismissSystemAlertsIfNeeded(app)
            if app.descendants(matching: .any)["charging_map_mode_picker"].waitForExistence(timeout: 1.2)
                || app.navigationBars["Colonnine vicine"].exists
                || app.navigationBars["Nearby chargers"].exists
                || app.buttons["Apri in Mappe"].exists
                || app.buttons["Open in Maps"].exists
                || app.maps.firstMatch.exists
                || app.textFields["charging_map_city_field"].exists {
                sheetOpen = true
                break
            }
            if attempt == 2 || attempt == 5 {
                openChargingMapEntry()
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.35))
        }
        XCTAssertTrue(sheetOpen, "charging map sheet should open")
        saveShot(app, name: "08_charging_map_sheet")

        var field = app.textFields["charging_map_city_field"]
        for _ in 0..<6 {
            activateChargingMapCityMode(app)
            dismissSystemAlertsIfNeeded(app)
            field = app.textFields["charging_map_city_field"]
            if field.waitForExistence(timeout: 3) { break }
            if app.textFields.firstMatch.waitForExistence(timeout: 1) {
                field = app.textFields.firstMatch
                break
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.4))
        }
        XCTAssertTrue(field.waitForExistence(timeout: 5), "city field for 08/08b")
        // 08b first: city mode with empty query → in-app fallback coordinate (distinct from Milano).
        RunLoop.current.run(until: Date().addingTimeInterval(3))
        dismissSystemAlertsIfNeeded(app)
        let mapChrome =
            app.descendants(matching: .any)["charging_map_mode_picker"].exists
            || app.navigationBars["Colonnine vicine"].exists
            || app.navigationBars["Nearby chargers"].exists
            || app.maps.firstMatch.exists
            || app.buttons["Apri in Mappe"].exists
            || app.buttons["Open in Maps"].exists
        XCTAssertTrue(mapChrome, "08/08b must be the charging map, not guides hub")
        saveShot(app, name: "08b_charging_map_fallback")

        field.tap()
        field.typeText("Milano")
        let search =
            app.buttons["charging_map_city_search"].exists
            ? app.buttons["charging_map_city_search"]
            : firstExistingButton(app, labels: ["Cerca", "Search"], timeout: 2)
        // Prefer keyboard Search/Return (submit) over map taps — map taps select pins.
        if app.keyboards.buttons["Search"].exists {
            app.keyboards.buttons["Search"].tap()
        } else if app.keyboards.buttons["Cerca"].exists {
            app.keyboards.buttons["Cerca"].tap()
        } else if app.keyboards.buttons["Return"].exists {
            app.keyboards.buttons["Return"].tap()
        } else {
            search?.tap()
        }
        RunLoop.current.run(until: Date().addingTimeInterval(6))
        dismissSystemAlertsIfNeeded(app)
        dismissKeyboardWithoutSelectingMapPin(app, cityField: field)
        dismissChargingPinSheetIfNeeded(app)
        RunLoop.current.run(until: Date().addingTimeInterval(0.4))
        saveShot(app, name: "08_charging_map_city")

        let cityURL = shotsDir.appendingPathComponent("08_charging_map_city.png")
        let fallbackURL = shotsDir.appendingPathComponent("08b_charging_map_fallback.png")
        let cityData = try Data(contentsOf: cityURL)
        let fallbackData = try Data(contentsOf: fallbackURL)
        XCTAssertNotEqual(cityData, fallbackData, "08 and 08b must be different screenshots")

        // Relaunch clean for 09 — dismissing the map sheet is flaky and can leave no tab bar.
        app.terminate()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchArguments += ["-UITesting", "-DisableAnimations"]
        XCUIDevice.shared.orientation = .portrait
        app.launchForUITest()
        dismissQuickStartIfNeeded(app)
        dismissSystemAlertsIfNeeded(app)
        let workshop = firstExistingButton(app, labels: ["Banco", "Workshop", "Bench"], timeout: 10)
        XCTAssertNotNil(workshop, "Workshop tab for 09 shot")
        workshop?.tap()
        let workshopReady =
            app.buttons["Dimmi la verità"].waitForExistence(timeout: 12)
            || app.buttons["Tell me the truth"].waitForExistence(timeout: 4)
            || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "Golf")).firstMatch
                .waitForExistence(timeout: 4)
        XCTAssertTrue(workshopReady, "Workshop bench visible for 09 shot")
        RunLoop.current.run(until: Date().addingTimeInterval(0.5))
        saveShot(app, name: "09_workshop_after_smoke")
    }

    /// Dynamic Type Accessibility XXXL — home + verdict Assunzioni (vertical, no EXIF).
    @MainActor
    func testSmokeDynamicTypeXXXL_HomeAndAssumptions() throws {
        let app = XCUIApplication()
        app.launchEnvironment["UITEST_PRESET_VEHICLES"] = "1"
        app.launchArguments += [
            "-UITesting",
            "-DisableAnimations",
            "-UIPreferredContentSizeCategoryName",
            "UICTContentSizeCategoryAccessibilityXXXL",
        ]
        app.launchForUITest()

        dismissQuickStartIfNeeded(app)
        dismissSystemAlertsIfNeeded(app)
        XCUIDevice.shared.orientation = .portrait
        saveShot(app, name: "10_home_xxxl")

        let tellMe = firstExistingButton(app, labels: ["Dimmi la verità", "Tell me the truth"], timeout: 12)
        XCTAssertNotNil(tellMe, "Simulate CTA at XXXL")
        tellMe?.tap()
        dismissSystemAlertsIfNeeded(app)

        let modify = firstExistingButton(
            app,
            labels: ["Modifica dati", "Change inputs", "Modify input"],
            timeout: 20
        )
        XCTAssertNotNil(modify, "Verdict should open at XXXL")

        // Expand “Assunzioni & trasparenza” (closed by default), then require the section hittable.
        let expandLabels = [
            "Assunzioni & trasparenza",
            "Assumptions & Transparency",
            "Assunzioni & Trasparenza",
        ]
        var expanded = false
        for _ in 0..<24 {
            if let btn = firstExistingButton(app, labels: expandLabels, timeout: 0.8), btn.isHittable {
                btn.tap()
                expanded = true
                break
            }
            scrollDown(app, times: 1)
        }
        XCTAssertTrue(expanded, "Must expand Assumptions & Transparency before shot 11")
        RunLoop.current.run(until: Date().addingTimeInterval(0.6))

        let assumptions = app.descendants(matching: .any)["verdict_assumptions_section"]
        var visible = false
        for _ in 0..<20 {
            if assumptions.exists, assumptions.isHittable {
                visible = true
                break
            }
            scrollDown(app, times: 1)
        }
        XCTAssertTrue(visible, "verdict_assumptions_section must be hittable before shot 11")
        saveShot(app, name: "11_verdict_assumptions_xxxl")
    }

    @MainActor
    private func dismissSystemAlertsIfNeeded(_ app: XCUIApplication) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        // Prefer deny so city-mode tests are not blocked waiting on location.
        // IT system alerts use a curly apostrophe in "l'uso".
        let labels = [
            "Non ora", "Not Now",
            "Non consentire", "Don’t Allow", "Don't Allow",
            "Allow While Using App",
            "Consenti durante l’uso", // curly ’
            "Consenti durante l'uso", // straight '
            "Consenti una volta",
            "Allow", "Consenti", "OK",
        ]
        for _ in 0..<5 {
            var tapped = false
            for label in labels {
                let spring = springboard.buttons[label]
                if spring.waitForExistence(timeout: 0.15) {
                    spring.tap()
                    tapped = true
                    break
                }
                let alert = app.alerts.buttons[label]
                if alert.exists {
                    alert.tap()
                    tapped = true
                    break
                }
            }
            if !tapped { break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        }
    }

    @MainActor
    private func dismissKeyboardIfNeeded(_ app: XCUIApplication) {
        dismissKeyboardWithoutSelectingMapPin(app, cityField: nil)
    }

    /// Chiude la tastiera senza tappi sulla mappa (aprirebbero la scheda pin).
    @MainActor
    private func dismissKeyboardWithoutSelectingMapPin(_ app: XCUIApplication, cityField: XCUIElement?) {
        guard app.keyboards.element.exists else { return }
        if app.keyboards.buttons["Search"].exists {
            app.keyboards.buttons["Search"].tap()
        } else if app.keyboards.buttons["Cerca"].exists {
            app.keyboards.buttons["Cerca"].tap()
        } else if app.keyboards.buttons["Return"].exists {
            app.keyboards.buttons["Return"].tap()
        } else if app.keyboards.buttons["Done"].exists {
            app.keyboards.buttons["Done"].tap()
        } else if app.keyboards.buttons["done"].exists {
            app.keyboards.buttons["done"].tap()
        } else if let cityField, cityField.exists {
            // Tap the search field itself (not the map) to resign first responder.
            cityField.tap()
            if app.keyboards.buttons["Return"].exists {
                app.keyboards.buttons["Return"].tap()
            }
        } else if let search = firstExistingButton(app, labels: ["Cerca", "Search"], timeout: 1) {
            search.tap()
        }
        // Never tap the map — Map(selection:) would open a pin sheet over 2/3 of the shot.
        RunLoop.current.run(until: Date().addingTimeInterval(0.35))
    }

    @MainActor
    private func dismissChargingPinSheetIfNeeded(_ app: XCUIApplication) {
        for _ in 0..<3 {
            let close = firstExistingButton(
                app,
                labels: ["Chiudi", "Close", "Fatto", "Done", "Cancel", "Annulla"],
                timeout: 1
            )
            let sheetLike =
                app.buttons["Indicazioni"].exists
                || app.buttons["Directions"].exists
                || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "a circa")).firstMatch.exists
                || app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", "about")).firstMatch.exists
            if let close, sheetLike || app.sheets.firstMatch.exists {
                close.tap()
                RunLoop.current.run(until: Date().addingTimeInterval(0.4))
            } else {
                break
            }
        }
    }

    @MainActor
    private func saveShot(_ app: XCUIApplication, name: String) {
        // Prefer simctl full-res PNG; then bake pixels and strip EXIF orientation (no Orientation=6).
        XCUIDevice.shared.orientation = .portrait
        let url = shotsDir.appendingPathComponent("\(name).png")
        let udid = ProcessInfo.processInfo.environment["SIMULATOR_UDID"] ?? "booted"
        let simctlOK = runSimctlScreenshot(udid: udid, path: url.path)
        let shot = XCUIScreen.main.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        do {
            if !simctlOK {
                try shot.pngRepresentation.write(to: url)
            }
            try normalizeSmokePNGOrientationTo1(at: url)
            try validateSmokePNG(at: url, name: name)
        } catch {
            XCTFail("Could not write smoke shot \(name): \(error)")
        }
    }

    /// Host-side `xcrun simctl io <udid> screenshot` (UI tests run under Simulator runtime).
    private func runSimctlScreenshot(udid: String, path: String) -> Bool {
        // Ensure simctl's shell helpers (`sort`, `head`) resolve even if PATH is stripped.
        setenv("PATH", "/usr/bin:/bin:/usr/sbin:/sbin:/usr/local/bin", 1)
        let args = ["/usr/bin/xcrun", "simctl", "io", udid, "screenshot", path]
        var cArgs = args.map { strdup($0) }
        cArgs.append(nil)
        defer { cArgs.forEach { if let p = $0 { free(p) } } }
        var pid: pid_t = 0
        let spawned = cArgs.withUnsafeBufferPointer { buf -> Int32 in
            posix_spawn(&pid, buf.baseAddress![0], nil, nil, buf.baseAddress!, environ)
        }
        guard spawned == 0 else { return false }
        var status: Int32 = 0
        waitpid(pid, &status, 0)
        return status == 0 && FileManager.default.fileExists(atPath: path)
    }

    /// Bake EXIF orientation into pixels and rewrite PNG with Orientation=1 (or no orientation tag).
    private func normalizeSmokePNGOrientationTo1(at url: URL) throws {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw NSError(domain: "SmokeShot", code: 1, userInfo: [NSLocalizedDescriptionKey: "cannot open PNG"])
        }
        let maxEdge: CGFloat = {
            if let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] {
                let w = props[kCGImagePropertyPixelWidth] as? CGFloat ?? 0
                let h = props[kCGImagePropertyPixelHeight] as? CGFloat ?? 0
                return max(w, h, 1)
            }
            return 4096
        }()
        let thumbOpts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxEdge,
        ]
        guard let oriented = CGImageSourceCreateThumbnailAtIndex(src, 0, thumbOpts as CFDictionary) else {
            throw NSError(domain: "SmokeShot", code: 2, userInfo: [NSLocalizedDescriptionKey: "cannot apply orientation"])
        }
        let tmp = url.deletingLastPathComponent().appendingPathComponent(url.lastPathComponent + ".tmp")
        guard let dest = CGImageDestinationCreateWithURL(tmp as CFURL, "public.png" as CFString, 1, nil) else {
            throw NSError(domain: "SmokeShot", code: 3, userInfo: [NSLocalizedDescriptionKey: "cannot create PNG dest"])
        }
        // Oriented pixels already baked — omit EXIF orientation tag (treated as 1).
        CGImageDestinationAddImage(dest, oriented, nil)
        guard CGImageDestinationFinalize(dest) else {
            throw NSError(domain: "SmokeShot", code: 4, userInfo: [NSLocalizedDescriptionKey: "cannot finalize PNG"])
        }
        _ = try? FileManager.default.removeItem(at: url)
        try FileManager.default.moveItem(at: tmp, to: url)
    }

    /// Portrait check uses displayed size (EXIF applied), then black-half on oriented pixels.
    private func validateSmokePNG(at url: URL, name: String) throws {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw NSError(domain: "SmokeShot", code: 5, userInfo: [NSLocalizedDescriptionKey: "\(name): cannot read PNG"])
        }
        let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] ?? [:]
        let pixelW = Int(props[kCGImagePropertyPixelWidth] as? Double ?? 0)
        let pixelH = Int(props[kCGImagePropertyPixelHeight] as? Double ?? 0)
        let orientation = props[kCGImagePropertyOrientation] as? Int ?? 1
        // TIFF/EXIF orientations 5–8 swap visual width/height vs raw pixel buffer.
        let displayedPortrait: Bool
        if (5...8).contains(orientation) {
            displayedPortrait = pixelW > pixelH // raw landscape → displayed portrait when rotated
        } else {
            displayedPortrait = pixelH > pixelW
        }
        XCTAssertTrue(
            displayedPortrait,
            "\(name) must be visually portrait (pixels \(pixelW)×\(pixelH), EXIF orientation \(orientation))"
        )
        XCTAssertTrue(
            props[kCGImagePropertyOrientation] == nil || orientation == 1,
            "\(name) must be saved without EXIF orientation (or Orientation=1), got \(orientation)"
        )

        let maxEdge = max(pixelW, pixelH, 1)
        let thumbOpts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxEdge,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, thumbOpts as CFDictionary) else {
            throw NSError(domain: "SmokeShot", code: 6, userInfo: [NSLocalizedDescriptionKey: "\(name): cannot materialize oriented pixels"])
        }
        XCTAssertGreaterThan(cg.height, cg.width, "\(name) oriented pixels must be portrait, got \(cg.width)×\(cg.height)")
        assertNoFullyBlackHalf(cgImage: cg, name: name)
    }

    /// Reject black-strip artifacts on left/right/top/bottom halves.
    private func assertNoFullyBlackHalf(cgImage: CGImage, name: String) {
        let w = cgImage.width
        let h = cgImage.height
        guard w > 10, h > 10 else {
            XCTFail("\(name): image too small \(w)×\(h)")
            return
        }
        guard let data = cgImage.dataProvider?.data,
              let ptr = CFDataGetBytePtr(data) else {
            XCTFail("\(name): cannot read pixels")
            return
        }
        let bpr = cgImage.bytesPerRow
        let bpp = max(1, cgImage.bitsPerPixel / 8)
        func regionMostlyBlack(x0: Int, x1: Int, y0: Int, y1: Int) -> Bool {
            var dark = 0
            var total = 0
            var y = y0
            while y < y1 {
                var x = x0
                while x < x1 {
                    let i = y * bpr + x * bpp
                    let r = Int(ptr[i])
                    let g = bpp > 1 ? Int(ptr[i + 1]) : r
                    let b = bpp > 2 ? Int(ptr[i + 2]) : r
                    if r < 8 && g < 8 && b < 8 { dark += 1 }
                    total += 1
                    x += max(1, (x1 - x0) / 24)
                }
                y += max(1, (y1 - y0) / 48)
            }
            return total > 0 && Double(dark) / Double(total) > 0.92
        }
        let midX = w / 2
        let midY = h / 2
        XCTAssertFalse(regionMostlyBlack(x0: 0, x1: midX, y0: 0, y1: h), "\(name): left half is fully black")
        XCTAssertFalse(regionMostlyBlack(x0: midX, x1: w, y0: 0, y1: h), "\(name): right half is fully black")
        XCTAssertFalse(regionMostlyBlack(x0: 0, x1: w, y0: 0, y1: midY), "\(name): top half is fully black")
        XCTAssertFalse(regionMostlyBlack(x0: 0, x1: w, y0: midY, y1: h), "\(name): bottom half is fully black")
    }

    @MainActor
    private func scrollDown(_ app: XCUIApplication, times: Int) {
        for _ in 0..<times {
            let start = CGVector(dx: 0.5, dy: 0.72)
            let end = CGVector(dx: 0.5, dy: 0.28)
            app.coordinate(withNormalizedOffset: start)
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: end))
            RunLoop.current.run(until: Date().addingTimeInterval(0.35))
        }
    }

    @MainActor
    private func firstExistingButton(
        _ app: XCUIApplication,
        labels: [String],
        timeout: TimeInterval = 3
    ) -> XCUIElement? {
        for (index, label) in labels.enumerated() {
            let button = app.buttons[label]
            let wait = index == 0 ? timeout : min(1.5, timeout)
            if button.waitForExistence(timeout: wait) {
                return button
            }
        }
        return nil
    }

    @MainActor
    private func firstExistingStatic(
        _ app: XCUIApplication,
        labels: [String],
        timeout: TimeInterval = 3
    ) -> XCUIElement? {
        for (index, label) in labels.enumerated() {
            let el = app.staticTexts[label]
            let wait = index == 0 ? timeout : min(1.2, timeout)
            if el.waitForExistence(timeout: wait) {
                return el
            }
        }
        // Buttons may wrap the expandable title
        return firstExistingButton(app, labels: labels, timeout: 1)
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
            "GET STARTED",
            "INIZIA",
            "Get Started",
        ]
        for label in labels {
            let button = app.buttons[label]
            if button.waitForExistence(timeout: 1.0) {
                button.tap()
                return
            }
        }
    }
}
