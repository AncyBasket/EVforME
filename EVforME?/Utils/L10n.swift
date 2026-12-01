//
//  L10n.swift
//  EVforME?
//
//  Created by Andrea Ancellotti on 29/01/26.
//
//  Usa la lingua del dispositivo: NSLocalizedString con Bundle.main
//  rispetta automaticamente le preferenze lingua (Impostazioni > Generali > Lingua e area).
//

import Foundation

enum L10n {
    /// Bundle da cui leggere le stringhe (rispetta la lingua del dispositivo).
    private static let bundle: Bundle = .main

    /// Restituisce la stringa localizzata per la chiave. La lingua è quella del dispositivo.
    static func string(_ key: String) -> String {
        NSLocalizedString(key, tableName: nil, bundle: bundle, value: key, comment: "")
    }

    /// Bridge args explicitly. Passing Swift `String` through `CVarArg...` into
    /// `String(format:locale:arguments:)` can malloc-abrt on iOS 18.x Simulator.
    static func format(_ key: String, _ arguments: Any...) -> String {
        let bridged: [any CVarArg] = arguments.map { arg in
            switch arg {
            case let value as String:
                return value as NSString
            case let value as Int:
                return value
            case let value as Int64:
                return value
            case let value as Double:
                return value
            case let value as Float:
                return value
            case let value as NSNumber:
                return value
            case let value as CVarArg:
                return value
            default:
                return String(describing: arg) as NSString
            }
        }
        return String(format: string(key), locale: nil, arguments: bridged)
    }
    
    // MARK: - App
    /// Brand name — never localized.
    static var appTitle: String { "EVforME?" }
    
    // MARK: - Input
    static var dailyKmQuestion: String { string("daily_km_question") }
    static var inputHeroSubtitle: String { string("input_hero_subtitle") }
    static var inputHeroBadge: String { string("input_hero_badge") }
    static var inputSection1Title: String { string("input_section_1_title") }
    static var inputSection1Subtitle: String { string("input_section_1_subtitle") }
    static var inputSection2Title: String { string("input_section_2_title") }
    static var inputSection2Subtitle: String { string("input_section_2_subtitle") }
    static var inputSection3Title: String { string("input_section_3_title") }
    static var inputSection3Subtitle: String { string("input_section_3_subtitle") }
    static var inputQuickVehiclesSubtitle: String { string("input_quick_vehicles_subtitle") }
    static var inputAdvancedDetailsTitle: String { string("input_advanced_details_title") }
    static var inputSection4Title: String { string("input_section_4_title") }
    static var inputSection4Subtitle: String { string("input_section_4_subtitle") }
    static var fuelPriceLabel: String { string("fuel_price_label") }
    static var fuelPriceLabelDiesel: String { string("fuel_price_label_diesel") }
    static var fuelPriceLabelLPG: String { string("fuel_price_label_lpg") }
    static var fuelPriceLabelCNG: String { string("fuel_price_label_cng") }
    static func fuelPriceA11yValuePerLiter(_ price: Double) -> String {
        format("fuel_price_a11y_value_per_liter", price)
    }
    static func fuelPriceA11yValuePerKg(_ price: Double) -> String {
        format("fuel_price_a11y_value_per_kg", price)
    }
    static func electricityPriceA11yValue(_ price: Double) -> String {
        format("electricity_price_a11y_value", price)
    }
    static var electricityPriceLabel: String { string("electricity_price_label") }
    static var ownershipYearsLabel: String { string("ownership_years_label") }
    static var yearSingular: String { string("year_singular") }
    static var yearPlural: String { string("year_plural") }
    static var areaTypeLabel: String { string("area_type_label") }
    static var areaTypeUrban: String { string("area_type_urban") }
    static var areaTypeMixed: String { string("area_type_mixed") }
    static var areaTypeUrbanDescription: String { string("area_type_urban_description") }
    static var areaTypeMixedDescription: String { string("area_type_mixed_description") }
    static var sourceVehicleLabel: String { string("source_vehicle_label") }
    static var targetVehicleLabel: String { string("target_vehicle_label") }
    static var sourceVehicleDescription: String { string("source_vehicle_description") }
    static var targetVehicleDescription: String { string("target_vehicle_description") }
    static var powertrainICE: String { string("powertrain_ice") }
    static var powertrainHEV: String { string("powertrain_hev") }
    static var powertrainEV: String { string("powertrain_ev") }
    static var powertrainPHEV: String { string("powertrain_phev") }
    /// Catalog picker fuel labels (IT-first: Benzina/Diesel/GPL/Metano → ICE, Ibrida, Elettrica).
    static var powertrainIceLabel: String { string("powertrain_ice_label") }
    static var powertrainPetrolLabel: String { string("powertrain_petrol_label") }
    static var powertrainDieselLabel: String { string("powertrain_diesel_label") }
    static var powertrainLpgLabel: String { string("powertrain_lpg_label") }
    static var powertrainCngLabel: String { string("powertrain_cng_label") }
    static var powertrainHevLabel: String { string("powertrain_hev_label") }
    static var powertrainPhevLabel: String { string("powertrain_phev_label") }
    static var powertrainEvLabel: String { string("powertrain_ev_label") }
    static var pickerFilterAll: String { string("picker_filter_all") }
    static var pickerFilterHev: String { string("picker_filter_hev") }
    static var pickerFilterLpg: String { string("picker_filter_lpg") }
    static var pickerFilterCng: String { string("picker_filter_cng") }
    static var currentVehicleShort: String { string("current_vehicle_short") }
    static var electrifiedVehicleShort: String { string("electrified_vehicle_short") }
    static var comparisonCardTitle: String { string("comparison_card_title") }
    static var comparisonOperatingPerKmCaption: String { string("comparison_operating_per_km_caption") }
    static var operatingCostEnterKmHint: String { string("operating_cost_enter_km_hint") }
    static var operatingCostIncompleteDataHint: String { string("operating_cost_incomplete_data_hint") }
    static var operatingCostUnavailableShort: String { string("operating_cost_unavailable_short") }
    static var vehicleSearchPlaceholder: String { string("vehicle_search_placeholder") }
    static var vehiclePickerButton: String { string("vehicle_picker_button") }
    static var vehiclePickerSearchTitle: String { string("vehicle_picker_search_title") }
    static var vehiclePickerMinCharsHint: String { string("vehicle_picker_min_chars_hint") }
    static var vehiclePickerNoResults: String { string("vehicle_picker_no_results") }
    static var vehiclePickerTryDifferent: String { string("vehicle_picker_try_different") }
    static var vehiclePickerClose: String { string("vehicle_picker_close") }
    static var vehiclePickerClear: String { string("vehicle_picker_clear") }
    static var vehiclePickerPopularBrands: String { string("vehicle_picker_popular_brands") }
    static var vehiclePickerChooseYear: String { string("vehicle_picker_choose_year") }
    static var vehiclePickerChooseYearOrVersion: String { string("vehicle_picker_choose_year_or_version") }
    static var vehiclePickerChooseVersion: String { string("vehicle_picker_choose_version") }
    static var vehiclePickerPickVersionForRange: String { string("vehicle_picker_pick_version_for_range") }
    static var vehiclePickerVersionA11yHint: String { string("vehicle_picker_version_a11y_hint") }
    static func pickerVersionMany(_ n: Int) -> String { format("picker_version_many", n) }
    static var vehiclePickerResultsCapped: String { string("vehicle_picker_results_capped") }
    static var vehiclePairSectionTitle: String { string("vehicle_pair_section_title") }
    static var vehiclePairTapToChoose: String { string("vehicle_pair_tap_to_choose") }
    static var vehiclePickerTabBrowse: String { string("vehicle_picker_tab_browse") }
    static var vehiclePickerTabSearch: String { string("vehicle_picker_tab_search") }
    static var vehiclePickerBrowseSubtitle: String { string("vehicle_picker_browse_subtitle") }
    static var vehiclePickerBackBrands: String { string("vehicle_picker_back_brands") }
    static var vehiclePickerBrandModelsSubtitle: String { string("vehicle_picker_brand_models_subtitle") }
    static var vehiclePickerFilterBrandsPlaceholder: String { string("vehicle_picker_filter_brands_placeholder") }
    static var vehicleIceCompact: String { string("vehicle_ice_compact") }
    static var vehicleIceSuv: String { string("vehicle_ice_suv") }
    static var vehicleEvCompact: String { string("vehicle_ev_compact") }
    static var vehicleEvSuv: String { string("vehicle_ev_suv") }
    static var vehicleNotSelected: String { string("vehicle_not_selected") }
    static var vehicleDimensionsLabel: String { string("vehicle_dimensions_label") }
    static var vehicleDimensionsNotSelected: String { string("vehicle_dimensions_not_selected") }
    static func vehicleDimensionsFormat(_ length: Double, _ width: Double, _ height: Double) -> String {
        format("vehicle_dimensions_format", length, width, height)
    }
    static func vehicleComparisonDimensions(_ from: String, _ to: String) -> String {
        format("vehicle_comparison_dimensions", from, to)
    }
    static var externalDimensionsLinkTitle: String { string("external_dimensions_link_title") }
    static var externalDimensionsLinkSubtitle: String { string("external_dimensions_link_subtitle") }
    static var externalDimensionsLinkA11yHint: String { string("external_dimensions_link_a11y_hint") }
    /// URL confronto dimensioni (sito esterno; uso leggero senza incorporare contenuti).
    static var externalAutomobileDimensionsComparisonURL: URL {
        URL(string: "https://www.automobiledimension.com/car-comparison.php")!
    }
    static var homeChargingToggle: String { string("home_charging_toggle") }
    static var chargingTypeHome: String { string("charging_type_home") }
    static var chargingTypeHomeDescription: String { string("charging_type_home_description") }
    static var chargingTypePublicSlow: String { string("charging_type_public_slow") }
    static var chargingTypePublicSlowDescription: String { string("charging_type_public_slow_description") }
    static var chargingTypePublicFast: String { string("charging_type_public_fast") }
    static var chargingTypePublicFastDescription: String { string("charging_type_public_fast_description") }
    static var chargingTypePublicUltraFast: String { string("charging_type_public_ultra_fast") }
    static var chargingTypePublicUltraFastDescription: String { string("charging_type_public_ultra_fast_description") }
    static var chargingTypeTeslaSupercharger: String { string("charging_type_tesla_supercharger") }
    static var chargingTypeTeslaSuperchargerDescription: String { string("charging_type_tesla_supercharger_description") }
    static var tellMeTheTruth: String { string("tell_me_the_truth") }
    static var simulateCtaA11yHint: String { string("simulate_cta_a11y_hint") }
    
    // MARK: - Verdict
    static var modifyInput: String { string("modify_input") }
    static var modifyInputA11yHint: String { string("modify_input_a11y_hint") }
    static var shareResult: String { string("share_result") }
    static var exportPDFReport: String { string("export_pdf_report") }
    static var sharePDFReport: String { string("share_pdf_report") }
    static var freeReportTitle: String { string("free_report_title") }
    static func freeReportSubtitle(_ years: Int) -> String { format("free_report_subtitle", years) }
    static var freeReportBadge: String { string("free_report_badge") }
    static var exportPDFA11yHint: String { string("export_pdf_a11y_hint") }
    static var talkToAdvisorA11yHint: String { string("talk_to_advisor_a11y_hint") }
    static var onboardingSkipA11yHint: String { string("onboarding_skip_a11y_hint") }
    static var guideOpenA11yHint: String { string("guide_open_a11y_hint") }
    static var privacyOpenA11yHint: String { string("privacy_open_a11y_hint") }
    static var fearEyebrow: String { string("fear_eyebrow") }
    static var realityEyebrow: String { string("reality_eyebrow") }
    static var pickerYearOne: String { string("picker_year_one") }
    static func pickerYearMany(_ n: Int) -> String { format("picker_year_many", n) }
    static var chartSeries: String { string("chart_series") }
    static var talkToAdvisor: String { string("talk_to_advisor") }
    static var leadSheetTitle: String { string("lead_sheet_title") }
    static var leadSheetSubtitle: String { string("lead_sheet_subtitle") }
    static var leadNamePlaceholder: String { string("lead_name_placeholder") }
    static var leadEmailPlaceholder: String { string("lead_email_placeholder") }
    static var leadCityPlaceholder: String { string("lead_city_placeholder") }
    static var leadConsentText: String { string("lead_consent_text") }
    static var leadSend: String { string("lead_send") }
    static var reportIncluded1: String { string("report_included_1") }
    static var reportIncluded2: String { string("report_included_2") }
    static var reportIncluded3: String { string("report_included_3") }
    // Honest verdict headlines (owned / purchase)
    static var verdictOwnedYesTitle: String { string("verdict_owned_yes_title") }
    static var verdictOwnedMaybeTitle: String { string("verdict_owned_maybe_title") }
    static var verdictOwnedRoughlyEvenTitle: String { string("verdict_owned_roughly_even_title") }
    static var verdictOwnedNotYetTitle: String { string("verdict_owned_not_yet_title") }
    static var verdictOwnedYesDescription: String { string("verdict_owned_yes_description") }
    static var verdictOwnedMaybeDescription: String { string("verdict_owned_maybe_description") }
    static var verdictOwnedRoughlyEvenDescription: String { string("verdict_owned_roughly_even_description") }
    static var verdictOwnedNotYetDescription: String { string("verdict_owned_not_yet_description") }
    static var verdictUnderHeadlineOwned: String { string("verdict_under_headline_owned") }
    static var verdictPurchaseYesTitle: String { string("verdict_purchase_yes_title") }
    static var verdictPurchaseMaybeTitle: String { string("verdict_purchase_maybe_title") }
    static var verdictPurchaseRoughlyEvenTitle: String { string("verdict_purchase_roughly_even_title") }
    static func verdictPurchaseNotYetTitle(_ years: Int) -> String { format("verdict_purchase_not_yet_title", years) }
    static func verdictPurchaseYesDescription(_ years: Int, _ opex: Int, _ premium: Int, _ payback: String) -> String {
        format("verdict_purchase_yes_description", years, opex, premium, payback)
    }
    static func verdictPurchaseMaybeDescription(_ years: Int, _ opex: Int, _ premium: Int, _ payback: String) -> String {
        format("verdict_purchase_maybe_description", years, opex, premium, payback)
    }
    static func verdictPurchaseRoughlyEvenDescription(_ years: Int) -> String {
        format("verdict_purchase_roughly_even_description", years)
    }
    static func verdictPurchaseNotYetDescription(_ years: Int, _ opex: Int, _ premium: Int, _ against: Int) -> String {
        format("verdict_purchase_not_yet_description", years, opex, premium, against)
    }
    static func verdictUnderHeadlinePurchase(_ years: Int) -> String {
        format("verdict_under_headline_purchase", years)
    }
    static func verdictProofBreakEvenBeyondYears(_ years: Int) -> String {
        format("verdict_proof_breakeven_beyond_years", years)
    }
    static var verdictRoughlyEvenAssumption: String { string("verdict_roughly_even_assumption") }
    static func verdictAIFallbackRoughlyEven(_ km: Int) -> String {
        format("verdict_ai_fallback_roughly_even", km)
    }
    static var shareVerdictRoughlyEven: String { string("share_verdict_roughly_even") }
    static var why: String { string("why") }
    static var whatThisMeans: String { string("what_this_means") }
    static func impactSaveBetween(_ min: Int, _ max: Int) -> String { format("impact_save_between", min, max) }
    static func impactChargePerWeek(_ count: Int?) -> String {
        guard let count else { return string("impact_charge_per_week_unavailable") }
        return String.localizedStringWithFormat(string("impact_charge_per_week"), count)
    }
    static var impactGasCostMore: String { string("impact_gas_cost_more") }
    static var shareSubject: String { string("share_subject") }
    static var shareMessage: String { string("share_message") }
    
    // MARK: - Onboarding
    static var getStarted: String { string("get_started") }
    static var onboardingTitle: String { string("onboarding_title") }
    static var onboardingSubtitle: String { string("onboarding_subtitle") }
    static var onboardingRowKm: String { string("onboarding_row_km") }
    static var onboardingRowChart: String { string("onboarding_row_chart") }
    static var onboardingRowFear: String { string("onboarding_row_fear") }

    // MARK: - Market / country
    static var marketSectionTitle: String { string("market_section_title") }
    static var marketSectionSubtitle: String { string("market_section_subtitle") }
    static var marketPickerLabel: String { string("market_picker_label") }
    static var marketOtherCountry: String { string("market_other_country") }
    static var nonItalyDataHonestyBanner: String { string("non_italy_data_honesty_banner") }
    static var nonItalyEnterPricesHint: String { string("non_italy_enter_prices_hint") }
    static var enterPricePlaceholder: String { string("enter_price_placeholder") }
    static var publicElectricityPriceLabel: String { string("public_electricity_price_label") }
    static var publicChargingEnterOwnPriceNote: String { string("public_charging_enter_own_price_note") }
    static var insuranceExcludedOutsideItalyNote: String { string("insurance_excluded_outside_italy_note") }
    static var marketMaintenanceEuroEstimateNote: String { string("market_maintenance_euro_estimate_note") }
    static var validationEnterFuelPriceForMarket: String { string("validation_enter_fuel_price_for_market") }
    static var validationEnterHomeElectricityPriceForMarket: String { string("validation_enter_home_electricity_price_for_market") }
    static var validationEnterPublicElectricityPriceForMarket: String { string("validation_enter_public_electricity_price_for_market") }
    static func marketMaintenanceSource(_ market: AppMarket) -> String {
        let rates = MarketMaintenanceRates.rates(for: market)
        return format(
            "market_maintenance_source",
            market.localizedName,
            Int(rates.iceEURPerYearAt15k.rounded()),
            Int(rates.evEURPerYearAt15k.rounded())
        )
    }
    
    // MARK: - Education / Fear vs Reality
    static var fearVsReality: String { string("fear_vs_reality") }
    static var commonFears: String { string("common_fears") }
    
    // MARK: - Comparison
    static var comparison5Year: String { string("comparison_5_year") }
    static func yearFormat(_ n: Int) -> String { format("year_format", n) }
    static var deepDiveCosts: String { string("deep_dive_costs") }
    static var deepDiveCostsClosed: String { string("deep_dive_costs_closed") }
    static var deepDiveCostsExplanation: String { string("deep_dive_costs_explanation") }
    static var deepDiveCostsTakeaway: String { string("deep_dive_costs_takeaway") }
    static var calculationExplanation: String { string("calculation_explanation") }
    static var calculationGasTitle: String { string("calculation_gas_title") }
    static func calculationGasFormula(
        _ km: Int,
        _ litersPerKm: Double,
        _ price: Double,
        _ energyCost: Double,
        _ yearlyCost: Double
    ) -> String {
        format("calculation_gas_formula", km, litersPerKm, price, energyCost, yearlyCost)
    }
    static func calculationGasTotal(_ years: Int, _ total: Int) -> String { format("calculation_gas_total", years, total) }
    static func calculationOpexBreakdown(
        _ energy: Double,
        _ maintenance: Double,
        _ taxes: Double,
        _ insurance: Double,
        _ yearlyCost: Double
    ) -> String {
        format("calculation_opex_breakdown", energy, maintenance, taxes, insurance, yearlyCost)
    }
    static var calculationEvTitle: String { string("calculation_ev_title") }
    static func calculationEvFormula(
        _ km: Int,
        _ kWhPerKm: Double,
        _ pricePerKWh: Double,
        _ energyCost: Double,
        _ yearlyCost: Double
    ) -> String {
        format("calculation_ev_formula", km, kWhPerKm, pricePerKWh, energyCost, yearlyCost)
    }
    static func calculationEvTotal(_ years: Int, _ total: Int) -> String { format("calculation_ev_total", years, total) }
    static func calculationChargingNote(
        _ weeklyCharges: Int?,
        needsVersionChoice: Bool = false,
        usesPrudentVariantBounds: Bool = false
    ) -> String {
        if let weeklyCharges {
            let base = format("calculation_charging_note", weeklyCharges)
            if usesPrudentVariantBounds {
                return base + " " + variantPrudentCalcNote
            }
            return base
        }
        if needsVersionChoice {
            return string("calculation_charging_note_pick_version")
        }
        return string("calculation_charging_note_unavailable")
    }

    static var chargesUnavailableShort: String { string("charges_unavailable_short") }
    static var chargesUnavailableCaption: String { string("charges_unavailable_caption") }
    static var chargesPickVersionCaption: String { string("charges_pick_version_caption") }
    static var variantPrudentCalcNote: String { string("variant_prudent_calc_note") }
    static func calculationSavings(_ years: Int, _ savings: Int) -> String { format("calculation_savings", years, savings) }
    static var savings: String { string("savings") }
    static var gasLabel: String { string("gas_label") }
    static var evLabel: String { string("ev_label") }
    
    // MARK: - Scenarios
    static var scenarioPessimistic: String { string("scenario_pessimistic") }
    static var scenarioRealistic: String { string("scenario_realistic") }
    static var scenarioOptimistic: String { string("scenario_optimistic") }
    static var scenarioTitle: String { string("scenario_title") }
    static var scenarioDescription: String { string("scenario_description") }
    static var scenarioDescriptionPessimistic: String { string("scenario_description_pessimistic") }
    static var scenarioDescriptionRealistic: String { string("scenario_description_realistic") }
    static var scenarioDescriptionOptimistic: String { string("scenario_description_optimistic") }
    
    // MARK: - Timeline Text
    static var timelinePessimistic1: String { string("timeline_pessimistic_1") }
    static var timelinePessimistic2: String { string("timeline_pessimistic_2") }
    static var timelinePessimistic3: String { string("timeline_pessimistic_3") }
    static var timelineRealistic1: String { string("timeline_realistic_1") }
    static var timelineRealistic2: String { string("timeline_realistic_2") }
    static var timelineRealistic3: String { string("timeline_realistic_3") }
    static var timelineOptimistic1: String { string("timeline_optimistic_1") }
    static var timelineOptimistic2: String { string("timeline_optimistic_2") }
    static var timelineOptimistic3: String { string("timeline_optimistic_3") }
    static func timelineDerivedEvAhead(_ year: Int, _ euros: Int) -> String {
        format("timeline_derived_ev_ahead", year, euros)
    }
    static func timelineDerivedCurrentAhead(_ year: Int, _ euros: Int) -> String {
        format("timeline_derived_current_ahead", year, euros)
    }
    static func timelineDerivedClose(_ year: Int) -> String {
        format("timeline_derived_close", year)
    }
    static var howItChangesOverTime: String { string("how_it_changes_over_time") }
    static var costsOverTime: String { string("costs_over_time") }
    static var costsOverTimeIntro: String { string("costs_over_time_intro") }
    static var costsChartTitle: String { string("costs_chart_title") }
    static var chartAxisOwnershipYear: String { string("chart_axis_ownership_year") }
    static var chartAxisCumulativeCost: String { string("chart_axis_cumulative_cost") }
    static var costsChartFootnote: String { string("costs_chart_footnote") }
    static var timeYear1: String { string("time_year1") }
    static var timeYear3: String { string("time_year3") }
    static var timeYear5: String { string("time_year5") }
    static var timeMessage: String { string("time_message") }
    
    // MARK: - Approfondimenti (Deep dive)
    static var deepDiveSectionTitle: String { string("deep_dive_section_title") }
    static var deepDiveSectionClosed: String { string("deep_dive_section_closed") }
    static var subsectionWhereNumbersTitle: String { string("subsection_where_numbers_title") }
    static var subsectionWhereNumbersBody: String { string("subsection_where_numbers_body") }
    static var consumptionRealWorldNote: String { string("consumption_real_world_note") }
    static var consumptionRealWorldLinkTitle: String { string("consumption_real_world_link_title") }
    static var subsectionEnvironmentTitle: String { string("subsection_environment_title") }
    static var subsectionEnvironmentBody: String { string("subsection_environment_body") }
    static var subsectionBatteryTitle: String { string("subsection_battery_title") }
    static var subsectionBatteryBody: String { string("subsection_battery_body") }
    static var subsectionIncentivesTitle: String { string("subsection_incentives_title") }
    static var subsectionIncentivesBody: String { string("subsection_incentives_body") }
    static var incentivesLinkTitle: String { string("incentives_link_title") }
    static var wallboxBonusLinkTitle: String { string("wallbox_bonus_link_title") }
    static var wallboxBonusLinkA11yHint: String { string("wallbox_bonus_link_a11y_hint") }
    
    // MARK: - Assumptions & Transparency
    static var assumptionsTransparency: String { string("assumptions_transparency") }
    static var assumptionCalculationsEstimates: String { string("assumption_calculations_estimates") }
    static var assumptionNoDataSent: String { string("assumption_no_data_sent") }
    static var assumptionAveragePrices: String { string("assumption_average_prices") }
    static var assumptionModelEstimatesNote: String { string("assumption_model_estimates_note") }
    static func assumptionConsumptionSourceEffectiveFormat(_ litersPer100: Double) -> String {
        format("assumption_consumption_source_effective_format", litersPer100)
    }
    static var assumptionConsumptionSourceUnknown: String { string("assumption_consumption_source_unknown") }
    static func assumptionConsumptionTargetEffectiveFormat(_ kWhPer100: Double) -> String {
        format("assumption_consumption_target_effective_format", kWhPer100)
    }
    static var assumptionConsumptionTargetUnknown: String { string("assumption_consumption_target_unknown") }
    static func assumptionFuelPriceFormat(_ price: Double) -> String {
        format("assumption_fuel_price_format", price)
    }
    static func assumptionElectricityWeightedFormat(
        _ homePrice: Double,
        _ homePct: Int,
        _ publicPrice: Double,
        _ publicPct: Int,
        _ average: Double
    ) -> String {
        format(
            "assumption_electricity_weighted_format",
            homePrice,
            homePct,
            publicPrice,
            publicPct,
            average
        )
    }
    static func assumptionElectricityHomeOnlyFormat(_ price: Double) -> String {
        format("assumption_electricity_home_only_format", price)
    }
    static func assumptionElectricityPublicOnlyFormat(_ price: Double) -> String {
        format("assumption_electricity_public_only_format", price)
    }
    static var assumptionMaintenance: String { string("assumption_maintenance") }
    static func assumptionMaintenance(for market: AppMarket) -> String {
        let rates = MarketMaintenanceRates.rates(for: market)
        return format(
            "assumption_maintenance_market",
            market.localizedName,
            Int(rates.iceEURPerYearAt15k.rounded()),
            Int(rates.evEURPerYearAt15k.rounded())
        )
    }
    static var assumptionTaxes: String { string("assumption_taxes") }
    static var assumptionElectricity: String { string("assumption_electricity") }
    
    // MARK: - Common Fears
    static func commonFearsBadge(_ count: Int) -> String { format("common_fears_badge", count) }
    
    // MARK: - Loading
    static var calculating: String { string("calculating") }
    static var calculatingSubtitle: String { string("calculating_subtitle") }

    // MARK: - Verdict proof (reference quality)
    static func verdictCompareLine(_ from: String, _ to: String) -> String {
        format("verdict_compare_line", from, to)
    }
    static func verdictProofSavingsValue(_ min: Int, _ max: Int) -> String {
        format("verdict_proof_savings_value", min, max)
    }
    static var verdictProofSavingsLabel: String { string("verdict_proof_savings_label") }
    static var verdictProofExtraCostLabel: String { string("verdict_proof_extra_cost_label") }

    /// Proof metric label: savings when positive, extra cost when the yearly range is non-positive.
    static func verdictProofMoneyLabel(for range: ClosedRange<Int>) -> String {
        range.upperBound <= 0 ? verdictProofExtraCostLabel : verdictProofSavingsLabel
    }

    /// Proof metric value with positive euro amounts (no "€-").
    static func verdictProofMoneyValue(for range: ClosedRange<Int>) -> String {
        if range.upperBound <= 0 {
            let a = abs(range.lowerBound)
            let b = abs(range.upperBound)
            return verdictProofSavingsValue(min(a, b), max(a, b))
        }
        return verdictProofSavingsValue(range.lowerBound, range.upperBound)
    }
    static var verdictProofChargesLabel: String { string("verdict_proof_charges_label") }
    static func verdictProofBreakEvenValue(_ months: Int) -> String {
        format("verdict_proof_breakeven_value", months)
    }
    static var verdictProofBreakEvenLabel: String { string("verdict_proof_breakeven_label") }
    static var verdictTrustStrip: String { string("verdict_trust_strip") }
    static var shareCardEyebrow: String { string("share_card_eyebrow") }
    static var shareCardWeekShort: String { string("share_card_week_short") }
    
    // MARK: - Validation
    static var validationMinKm: String { string("validation_min_km") }
    static var validationMaxKm: String { string("validation_max_km") }
    static var validationSourceVehicleRequired: String { string("validation_source_vehicle_required") }
    static var validationTargetVehicleRequired: String { string("validation_target_vehicle_required") }
    static var validationFuelPositive: String { string("validation_fuel_positive") }
    static var validationFuelHigh: String { string("validation_fuel_high") }
    static var validationElectricityPositive: String { string("validation_electricity_positive") }
    static var validationElectricityHigh: String { string("validation_electricity_high") }
    static var validationMissingFuelConsumption: String { string("validation_missing_fuel_consumption") }
    static var validationMissingEnergyConsumption: String { string("validation_missing_energy_consumption") }
    static var validationIncompleteCatalogEnterFuel: String { string("validation_incomplete_catalog_enter_fuel") }
    static var validationIncompleteCatalogEnterEnergy: String { string("validation_incomplete_catalog_enter_energy") }
    static var validationIncompleteCatalogEnterRange: String { string("validation_incomplete_catalog_enter_range") }
    static var validationElectricRangeInvalid: String { string("validation_electric_range_invalid") }
    static var validationPHEVFuelTooLowForCalc: String { string("validation_phev_fuel_too_low_for_calc") }
    static var incompleteCatalogDataTitle: String { string("incomplete_catalog_data_title") }
    static var incompleteCatalogDataBodyPHEV: String { string("incomplete_catalog_data_body_phev") }
    static var incompleteCatalogDataBodyPHEVEnergyOnly: String { string("incomplete_catalog_data_body_phev_energy_only") }
    static var incompleteCatalogDataBodyPHEVFuelOnly: String { string("incomplete_catalog_data_body_phev_fuel_only") }
    static var incompleteCatalogDataBodyPHEVRangeOnly: String { string("incomplete_catalog_data_body_phev_range_only") }
    static var incompleteCatalogDataBodyBEV: String { string("incomplete_catalog_data_body_bev") }
    static func incompleteCatalogRangeEstimateHint(_ km: Int) -> String {
        format("incomplete_catalog_range_estimate_hint", km)
    }
    static var incompleteCatalogFuelField: String { string("incomplete_catalog_fuel_field") }
    static var incompleteCatalogEnergyField: String { string("incomplete_catalog_energy_field") }
    static var incompleteCatalogRangeField: String { string("incomplete_catalog_range_field") }
    static var incompleteCatalogBatteryField: String { string("incomplete_catalog_battery_field") }
    static var incompleteCatalogWeightedEnergyHonesty: String { string("incomplete_catalog_weighted_energy_honesty") }
    static var validationUnknownSourceVehicle: String { string("validation_unknown_source_vehicle") }
    static var validationUnknownTargetVehicle: String { string("validation_unknown_target_vehicle") }
    static var validationMinYears: String { string("validation_min_years") }
    static var validationMaxYears: String { string("validation_max_years") }
    static var checkInputValues: String { string("check_input_values") }
    
    // MARK: - Simulator (reasons & fear/reality)
    static func chargePerWeek(_ n: Int) -> String {
        String.localizedStringWithFormat(string("charge_per_week"), n)
    }

    /// Stima ricariche/sett. da autonomia dichiarata; `nil` → non disponibile.
    static func chargePerWeekLine(_ n: Int?) -> String {
        guard let n else { return string("charge_per_week_unavailable") }
        return chargePerWeek(n)
    }
    static func saveUpToPerYear(_ n: Int) -> String { format("save_up_to_per_year", n) }
    static var saveCurrentCheaper: String { string("save_current_cheaper") }
    static var realityCurrentCheaper: String { string("reality_current_cheaper") }
    static func switchingFromTo(_ from: String, _ to: String) -> String { format("switching_from_to", from, to) }
    static var homeChargingEasier: String { string("home_charging_easier") }
    static var publicChargingManageable: String { string("public_charging_manageable") }
    static var fearRunOutBattery: String { string("fear_run_out_battery") }
    static var realityChargingFewTimes: String { string("reality_charging_few_times") }
    static func realityChargingAboutTimes(_ n: Int) -> String {
        String.localizedStringWithFormat(string("reality_charging_about_times"), n)
    }
    static var fearChargingComplicated: String { string("fear_charging_complicated") }
    static var realityPublicCharging: String { string("reality_public_charging") }
    static var fearEvsUnreliable: String { string("fear_evs_unreliable") }
    static var realityFewerParts: String { string("reality_fewer_parts") }
    static var fearCostsTooMuch: String { string("fear_costs_too_much") }
    static func realitySavePerYear(_ min: Int, _ max: Int) -> String { format("reality_save_per_year", min, max) }
    
    // MARK: - Share
    static var shareTitle: String { string("share_title") }
    static var shareVerdictYes: String { string("share_verdict_yes") }
    static var shareVerdictMaybe: String { string("share_verdict_maybe") }
    static var shareVerdictNotYet: String { string("share_verdict_not_yet") }
    static func shareWeeklyCharges(_ n: Int?) -> String {
        guard let n else { return string("share_weekly_charges_unavailable") }
        return format("share_weekly_charges", n)
    }
    static func shareYearlySavings(_ min: Int, _ max: Int) -> String { format("share_yearly_savings", min, max) }
    static var shareKeyReasons: String { string("share_key_reasons") }
    static var shareSignature: String { string("share_signature") }

    // MARK: - Shell & guides
    /// Anno a due cifre per il badge “Lab ’YY” — sempre calendario gregoriano.
    static func shellEditionYearYY(
        from date: Date = Date(),
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> Int {
        calendar.component(.year, from: date) % 100
    }

    static var shellEditionMark: String {
        format("shell_edition_mark", shellEditionYearYY())
    }
    static var shellTaglineWorkshop: String { string("shell_tagline_workshop") }
    static var shellTaglineGuides: String { string("shell_tagline_guides") }
    static var shellTabWorkshop: String { string("shell_tab_workshop") }
    static var shellTabGuides: String { string("shell_tab_guides") }
    static var shellTabWorkshopA11yHint: String { string("shell_tab_workshop_a11y_hint") }
    static var shellTabGuidesA11yHint: String { string("shell_tab_guides_a11y_hint") }
    static var verdictModalTitle: String { string("verdict_modal_title") }
    static var verdictModalSubtitle: String { string("verdict_modal_subtitle") }
    static var verdictModalCloseA11y: String { string("verdict_modal_close_a11y") }
    static func verdictHeaderA11yLabel(resultTitle: String) -> String {
        format("verdict_header_a11y", resultTitle)
    }
    static var guidesHubTitle: String { string("guides_hub_title") }
    static var guidesHubIntro: String { string("guides_hub_intro") }
    static var guidesCardTapHint: String { string("guides_card_tap_hint") }
    static var guidesCardA11yHint: String { string("guides_card_a11y_hint") }
    static var guidesSheetClose: String { string("guides_sheet_close") }
    static var guideTopicRangeTitle: String { string("guide_topic_range_title") }
    static var guideTopicRangeBody: String { string("guide_topic_range_body") }
    static var guideTopicChargingTitle: String { string("guide_topic_charging_title") }
    static var guideTopicChargingBody: String { string("guide_topic_charging_body") }
    static var guideTopicBatteryTitle: String { string("guide_topic_battery_title") }
    static var guideTopicBatteryBody: String { string("guide_topic_battery_body") }
    static var guideTopicTotalCostTitle: String { string("guide_topic_total_cost_title") }
    static var guideTopicTotalCostBody: String { string("guide_topic_total_cost_body") }

    // MARK: - Accessibility (extra)
    static var expandableA11yHint: String { string("expandable_a11y_hint") }
    static var expandableA11yExpanded: String { string("expandable_a11y_expanded") }
    static var expandableA11yCollapsed: String { string("expandable_a11y_collapsed") }
    static var validationA11yTitle: String { string("validation_a11y_title") }
    static var vehiclePickerTabsA11yHint: String { string("vehicle_picker_tabs_a11y_hint") }
    static var vehiclePickerBrandA11yHint: String { string("vehicle_picker_brand_a11y_hint") }
    static var vehiclePickerSelectA11yHint: String { string("vehicle_picker_select_a11y_hint") }
    static var shareLinkA11yHint: String { string("share_link_a11y_hint") }
    static var fearVsRealityA11yFearPrefix: String { string("fear_vs_reality_a11y_fear_prefix") }
    static var fearVsRealityA11yRealityPrefix: String { string("fear_vs_reality_a11y_reality_prefix") }
    static var costsChartA11ySummary: String { string("costs_chart_a11y_summary") }
    static var costsChartA11yHint: String { string("costs_chart_a11y_hint") }
    static var scenarioChipA11yHint: String { string("scenario_chip_a11y_hint") }
    static var incentivesLinkA11yHint: String { string("incentives_link_a11y_hint") }
    static var vehiclePickerBackA11yHint: String { string("vehicle_picker_back_a11y_hint") }

    // MARK: - AI verdict explanation
    static var verdictAISectionTitle: String { string("verdict_ai_section_title") }
    /// Plurali su `charges` via stringsdict; arg1 = charges (plural), poi km, min, max.
    static func verdictAIFallbackYes(
        km: Int,
        min: Int,
        max: Int,
        charges: Int?,
        hasHomeCharging: Bool
    ) -> String {
        guard let charges else {
            let key = hasHomeCharging
                ? "verdict_ai_fallback_yes_no_charges"
                : "verdict_ai_fallback_yes_public_no_charges"
            return String.localizedStringWithFormat(string(key), km, min, max)
        }
        let key = hasHomeCharging ? "verdict_ai_fallback_yes" : "verdict_ai_fallback_yes_public"
        return String.localizedStringWithFormat(string(key), charges, km, min, max)
    }
    static func verdictAIFallbackMaybe(_ km: Int, _ min: Int, _ max: Int) -> String {
        format("verdict_ai_fallback_maybe", km, min, max)
    }
    /// Plurali su `charges` via stringsdict; arg1 = charges, arg2 = km.
    static func verdictAIFallbackNotYet(_ km: Int, _ charges: Int?) -> String {
        guard let charges else {
            return String.localizedStringWithFormat(string("verdict_ai_fallback_not_yet_no_charges"), km)
        }
        return String.localizedStringWithFormat(string("verdict_ai_fallback_not_yet"), charges, km)
    }

    // MARK: - Break-even
    static func breakEvenMonthsReason(_ months: Int) -> String { format("break_even_months_reason", months) }
    static var breakEvenNotReachedReason: String { string("break_even_not_reached_reason") }
    static func breakEvenMonthsBadge(_ months: Int) -> String { format("break_even_months_badge", months) }
    static var openLastVerdictDialog: String { string("open_last_verdict_dialog") }

    // MARK: - Trip / purchase / incentives / history / sources / OCR / PDF
    static var tripProfileLabel: String { string("trip_profile_label") }
    static var tripProfileCustom: String { string("trip_profile_custom") }
    static var tripProfileCommuter: String { string("trip_profile_commuter") }
    static var tripProfileWeekend: String { string("trip_profile_weekend") }
    static var tripProfileCustomSubtitle: String { string("trip_profile_custom_subtitle") }
    static var tripProfileCommuterSubtitle: String { string("trip_profile_commuter_subtitle") }
    static var tripProfileWeekendSubtitle: String { string("trip_profile_weekend_subtitle") }
    static var purchasePricesTitle: String { string("purchase_prices_title") }
    static var purchasePricesVerdictNote: String { string("purchase_prices_verdict_note") }
    static var sourcePurchasePriceLabel: String { string("source_purchase_price_label") }
    static var targetPurchasePriceLabel: String { string("target_purchase_price_label") }
    static var includeIncentivesToggle: String { string("include_incentives_toggle") }
    static var includeIncentivesHint: String { string("include_incentives_hint") }
    static var includeIncentivesClosedNote: String { string("include_incentives_closed_note") }
    static var comparisonIntentSectionTitle: String { string("comparison_intent_section_title") }
    static var comparisonIntentPurchaseTitle: String { string("comparison_intent_purchase_title") }
    static var comparisonIntentPurchaseSubtitle: String { string("comparison_intent_purchase_subtitle") }
    static var comparisonIntentOwnedTitle: String { string("comparison_intent_owned_title") }
    static var comparisonIntentOwnedSubtitle: String { string("comparison_intent_owned_subtitle") }
    static var comparisonIntentOwnedReason: String { string("comparison_intent_owned_reason") }
    static func opexSavingsOnlyReason(_ euro: Int) -> String { format("opex_savings_only_reason", euro) }
    static func opexSavingsLimitedReason(_ euro: Int) -> String { format("opex_savings_limited_reason", euro) }
    static func incentivesIncludedReason(_ euro: Int) -> String { format("incentives_included_reason", euro) }
    static var incentivesTransparencyNote: String { string("incentives_transparency_note") }
    static var sourcesSectionTitle: String { string("sources_section_title") }
    static var sourceCatalogNote: String {
        format("source_catalog_note", VehicleCatalogService.bundledSeedVersion)
    }
    static var sourcePricesNote: String { string("source_prices_note") }
    static var historySectionTitle: String { string("history_section_title") }
    static var historyEmpty: String { string("history_empty") }
    static var historyClosedHint: String { string("history_closed_hint") }
    static var stickerScanTitle: String { string("sticker_scan_title") }
    static var stickerScanButton: String { string("sticker_scan_button") }
    static var stickerScanHint: String { string("sticker_scan_hint") }
    static var stickerScanFoundFuel: String { string("sticker_scan_found_fuel") }
    static var stickerScanFoundEnergy: String { string("sticker_scan_found_energy") }
    static var stickerScanNothing: String { string("sticker_scan_nothing") }
    static var quickStartTitle: String { string("quick_start_title") }
    static var quickStartSubtitle: String { string("quick_start_subtitle") }
    static var quickStartContinue: String { string("quick_start_continue") }
    static var quickStartSkipFull: String { string("quick_start_skip_full") }
    static var quickStartThirtySecondTitle: String { string("quick_start_thirty_second_title") }
    static var quickStartThirtySecondHint: String { string("quick_start_thirty_second_hint") }
    static var quickStartCurrentCar: String { string("quick_start_current_car") }
    static var quickStartSeeVerdict: String { string("quick_start_see_verdict") }
    static var quickStartCustomize: String { string("quick_start_customize") }
    static var widgetBumpFuelTitle: String { string("widget_bump_fuel_title") }
    static var stickerOverrideAppliedReason: String { string("sticker_override_applied_reason") }
    static var stickerClearOverride: String { string("sticker_clear_override") }
    static var historyRestoreHint: String { string("history_restore_hint") }

    // MARK: - Retention 1.1 — ultimo confronto
    static var lastComparisonTitle: String { string("last_comparison_title") }

    /// History / reopen: saved vehicle id no longer in catalog.
    static func catalogVehicleNoLongerAvailable(_ name: String) -> String {
        format("catalog_vehicle_no_longer_available", name)
    }

    static var catalogVehiclePickAnother: String { string("catalog_vehicle_pick_another") }
    static var catalogVehiclePickVersion: String { string("catalog_vehicle_pick_version") }
    static var catalogVehicleChooseAction: String { string("catalog_vehicle_choose_action") }
    static var lastComparisonReopen: String { string("last_comparison_reopen") }
    static var lastComparisonRecalculate: String { string("last_comparison_recalculate") }
    static var lastComparisonRestoreForm: String { string("last_comparison_restore_form") }
    static var lastComparisonDataUnchanged: String { string("last_comparison_data_unchanged") }
    static func lastComparisonDataChanged(_ min: Int, _ max: Int) -> String {
        format("last_comparison_data_changed", min, max)
    }
    static var retentionNotifTitle: String { string("retention_notif_title") }
    static var retentionNotifBody: String { string("retention_notif_body") }
    static var dataUpdatedBadgeBundled: String { string("data_updated_badge_bundled") }
    static func dataUpdatedBadgeAt(_ when: String) -> String { format("data_updated_badge_at", when) }

    static var validationPurchaseTooLow: String { string("validation_purchase_too_low") }
    static var validationPurchaseTooHigh: String { string("validation_purchase_too_high") }
    static var validationStickerFuelRange: String { string("validation_sticker_fuel_range") }
    static var validationStickerEnergyRange: String { string("validation_sticker_energy_range") }
    static func yearlyKmValue(_ km: Int) -> String { format("yearly_km_value", km) }
    static var phevBlendReason: String { string("phev_blend_reason") }
    static var phevRangeEstimateNote: String { string("phev_range_estimate_note") }
    static var catalogLowConfidenceNote: String { string("catalog_low_confidence_note") }
    static func catalogQualityScore(_ score: Int) -> String { format("catalog_quality_score_format", score) }
    static var insuranceIncludedReason: String { string("insurance_included_reason") }
    static var insuranceAnnualOptionalLabel: String { string("insurance_annual_optional_label") }
    static var insuranceAnnualOptionalPlaceholder: String { string("insurance_annual_optional_placeholder") }
    static var kaskoTheftToggle: String { string("kasko_theft_toggle") }
    static var kaskoTheftAmountLabel: String { string("kasko_theft_amount_label") }
    static var kaskoTheftAmountPlaceholder: String { string("kasko_theft_amount_placeholder") }
    static var evBookletPowerKwP2SourceLabel: String { string("ev_booklet_power_kw_p2_source_label") }
    static var evBookletPowerKwP2TargetLabel: String { string("ev_booklet_power_kw_p2_target_label") }
    static var evBookletPowerKwP2Placeholder: String { string("ev_booklet_power_kw_p2_placeholder") }
    static var evBookletPowerKwP2Hint: String { string("ev_booklet_power_kw_p2_hint") }
    static var thermalBookletPowerKwP2SourceLabel: String { string("thermal_booklet_power_kw_p2_source_label") }
    static var thermalBookletPowerKwP2TargetLabel: String { string("thermal_booklet_power_kw_p2_target_label") }
    static var thermalBookletPowerKwP2Hint: String { string("thermal_booklet_power_kw_p2_hint") }
    static var phevCatalogUsaNote: String { string("phev_catalog_usa_note") }
    static var phevCatalogEpaVehicleNote: String { string("phev_catalog_epa_vehicle_note") }
    static var phevWeightedEnergyNote: String { string("phev_weighted_energy_note") }
    static var italianRegionLabel: String { string("italian_region_label") }
    static var italianRegionUnspecified: String { string("italian_region_unspecified") }
    static var italianRegionOtherUnknown: String { string("italian_region_other_unknown") }
    static var italianRegionHint: String { string("italian_region_hint") }
    static var italianRegionBolloNoteMolise: String { string("italian_region_bollo_note_molise") }
    static var italianRegionBolloNoteBolzano: String { string("italian_region_bollo_note_bolzano") }
    static var italianRegionBolloNoteTrento: String { string("italian_region_bollo_note_trento") }
    static var italianRegionBolloNoteSicilia: String { string("italian_region_bollo_note_sicilia") }
    static var italianRegionBolloNoteValleDAosta: String { string("italian_region_bollo_note_valledaosta") }
    static var italianRegionBolloNoteNationalEstimate: String { string("italian_region_bollo_note_national_estimate") }
    static var italianRegionBolloNoteNationalThermal: String { string("italian_region_bollo_note_national_thermal") }
    static var partialTotalBolloUnknown: String { string("partial_total_bollo_unknown") }
    static var italyKitBolloBothUnknown: String { string("italy_kit_bollo_both_unknown") }
    static func italyKitBolloRowSourceUnknown(_ ev: Int) -> String {
        format("italy_kit_bollo_row_source_unknown", ev)
    }
    static var kaskoAmountRequired: String { string("kasko_amount_required") }
    static var publicChargingTypeLabel: String { string("public_charging_type_label") }
    static var publicChargingSourceNote: String {
        format("public_charging_source_note", PublicChargingPriceDefaults.localizedSourceMonthYear())
    }
    static var publicChargingSourceLinkTitle: String { string("public_charging_source_link_title") }
    static func electricityEurostatPeriod(_ period: String) -> String {
        format("electricity_eurostat_period", period)
    }
    static var calculationCurrentCheaper: String { string("calculation_current_cheaper") }
    static func impactCurrentCheaper() -> String { string("impact_current_cheaper") }
    static var shareCurrentCheaper: String { string("share_current_cheaper") }
    static var lastComparisonDataChangedCheaper: String { string("last_comparison_data_changed_cheaper") }
    static func calculationEvFormulaFull(
        _ km: Int,
        _ kWhPerKm: Double,
        _ pricePerKWh: Double,
        _ areaMult: Double,
        _ tripMult: Double,
        _ scenarioMult: Double,
        _ energyCost: Double,
        _ yearlyCost: Double
    ) -> String {
        format(
            "calculation_ev_formula_full",
            km, kWhPerKm, pricePerKWh, areaMult, tripMult, scenarioMult, energyCost, yearlyCost
        )
    }
    static var leadSavedLocally: String { string("lead_saved_locally") }
    static var leadSentRemote: String { string("lead_sent_remote") }
    static var leadSendFailed: String { string("lead_send_failed") }
    static var leadSendUnavailable: String { string("lead_send_unavailable") }
    static var leadConsentRequired: String { string("lead_consent_required") }
    static var tcoExtrasTitle: String { string("tco_extras_title") }
    static var tcoExtrasClosed: String { string("tco_extras_closed") }
    static var tcoExtrasIntro: String { string("tco_extras_intro") }
    static func tcoInsuranceRow(_ ice: Int, _ ev: Int) -> String { format("tco_insurance_row", ice, ev) }
    static func tcoResidualRow(_ years: Int, _ ice: Int, _ ev: Int) -> String { format("tco_residual_row", years, ice, ev) }
    static var tcoResidualNote: String { string("tco_residual_note") }
    static var pricesFreshJustNow: String { string("prices_fresh_just_now") }
    static func pricesFreshMinutesAgo(_ minutes: Int) -> String { format("prices_fresh_minutes_ago", minutes) }
    static func pricesFreshAsOf(_ date: String) -> String { format("prices_fresh_as_of", date) }
    static var pricesFreshOfflineGeneric: String { string("prices_fresh_offline_generic") }

    // MARK: - Kit Italia 1.2
    static var italyKitCostsTitle: String { string("italy_kit_costs_title") }
    static var italyKitDisclaimer: String { string("italy_kit_disclaimer") }
    static func italyKitBolloRow(_ ice: Int, _ ev: Int) -> String { format("italy_kit_bollo_row", ice, ev) }
    static func italyKitBolloRowEVUnknown(_ ice: Int) -> String { format("italy_kit_bollo_row_ev_unknown", ice) }
    static func calculationOpexBreakdownTaxesUnknown(
        _ energy: Double,
        _ maintenance: Double,
        _ insurance: Double,
        _ yearlyCost: Double
    ) -> String {
        format("calculation_opex_breakdown_taxes_unknown", energy, maintenance, insurance, yearlyCost)
    }
    static func italyKitInsuranceRow(_ ice: Int, _ ev: Int) -> String { format("italy_kit_insurance_row", ice, ev) }
    static func italyKitMaintenanceRow(_ ice: Int, _ ev: Int) -> String { format("italy_kit_maintenance_row", ice, ev) }
    static var incentiveWindowSectionTitle: String { string("incentive_window_section_title") }
    static var incentiveWindowVerifyOfficial: String { string("incentive_window_verify_official") }
    static func incentiveWindowBuyBy(_ date: String) -> String { format("incentive_window_buy_by", date) }
    static var incentiveWindowOpenNoEnd: String { string("incentive_window_open_no_end") }
    static var incentiveWindowPossiblyStale: String { string("incentive_window_possibly_stale") }
    static var incentiveWindowPossiblyStaleDetail: String { string("incentive_window_possibly_stale_detail") }
    static var incentiveWindowClosedMASE2025: String { string("incentive_window_closed_mase_2025") }
    static func incentiveWindowStarts(_ date: String) -> String { format("incentive_window_starts", date) }
    static var incentiveWindowMASEOfficialLinkTitle: String { string("incentive_window_mase_official_link_title") }
    static var incentiveWindowMASEOfficialLinkA11yHint: String { string("incentive_window_mase_official_link_a11y_hint") }
    static var guideTopicRoadTaxTitle: String { string("guide_topic_road_tax_title") }
    static var guideTopicRoadTaxBody: String { string("guide_topic_road_tax_body") }

    // MARK: - Colonnine 1.3
    static var chargingMapEntryTitle: String { string("charging_map_entry_title") }
    static var chargingMapEntrySubtitle: String { string("charging_map_entry_subtitle") }
    static var chargingMapEntryA11yHint: String { string("charging_map_entry_a11y_hint") }
    static var chargingMapTitle: String { string("charging_map_title") }
    static var chargingMapDisclaimer: String { string("charging_map_disclaimer") }
    static var chargingMapModeLabel: String { string("charging_map_mode_label") }
    static var chargingMapModeLocation: String { string("charging_map_mode_location") }
    static var chargingMapModeCity: String { string("charging_map_mode_city") }
    static var chargingMapCityPlaceholder: String { string("charging_map_city_placeholder") }
    static var chargingMapSearch: String { string("charging_map_search") }
    static var chargingMapOpenInMaps: String { string("charging_map_open_in_maps") }
    static var chargingMapDirections: String { string("charging_map_directions") }
    static var chargingMapSearchCenter: String { string("charging_map_search_center") }
    static var chargingMapUnnamedStation: String { string("charging_map_unnamed_station") }
    static func chargingMapDistance(_ value: String) -> String { format("charging_map_distance", value) }
    static var chargingMapNoResults: String { string("charging_map_no_results") }
    static var chargingMapSearchFailed: String { string("charging_map_search_failed") }
    static var chargingMapLocationDenied: String { string("charging_map_location_denied") }
    static var chargingMapLocationUnavailable: String { string("charging_map_location_unavailable") }
    static var chargingMapUsingFallbackCity: String { string("charging_map_using_fallback_city") }
    static var chargingMapCityNotFound: String { string("charging_map_city_not_found") }
    static var chargingMapVerdictNudgeTitle: String { string("charging_map_verdict_nudge_title") }
    static var chargingMapVerdictNudgeBody: String { string("charging_map_verdict_nudge_body") }
    static var chargingMapOpenSettings: String { string("charging_map_open_settings") }

    // MARK: - Come calcoliamo
    static var howWeCalculateTitle: String { string("how_we_calculate_title") }
    static var howWeCalculateIntro: String { string("how_we_calculate_intro") }
    static var howWeCalculateModelEstimatesNote: String { string("how_we_calculate_model_estimates_note") }
    static var howWeCalculateEntryTitle: String { string("how_we_calculate_entry_title") }
    static var howWeCalculateEntrySubtitle: String { string("how_we_calculate_entry_subtitle") }
    static var howWeCalculateEntryA11yHint: String { string("how_we_calculate_entry_a11y_hint") }
    static var howWeCalculateRoleSource: String { string("how_we_calculate_role_source") }
    static var howWeCalculateRoleTarget: String { string("how_we_calculate_role_target") }
    static var howWeCalculateConsumptionHeading: String { string("how_we_calculate_consumption_heading") }
    static func howWeCalculateSourceFormat(_ source: String) -> String {
        format("how_we_calculate_source_format", source)
    }
    static var howWeCalculateSourceCategoryEEA: String { string("how_we_calculate_source_category_eea") }
    static var howWeCalculateSourceCategoryNEDC: String { string("how_we_calculate_source_category_nedc") }
    static var howWeCalculateSourceCategoryEPA: String { string("how_we_calculate_source_category_epa") }
    static var howWeCalculateSourceCategoryManufacturer: String { string("how_we_calculate_source_category_manufacturer") }
    static var howWeCalculateSourceCategoryEstimate: String { string("how_we_calculate_source_category_estimate") }
    static var howWeCalculateSourceCategoryUnknown: String { string("how_we_calculate_source_category_unknown") }
    static var howWeCalculateOpenSource: String { string("how_we_calculate_open_source") }
    static func howWeCalculateConfidenceFormat(_ band: String) -> String {
        format("how_we_calculate_confidence_format", band)
    }
    static var howWeCalculateConfidenceHigh: String { string("how_we_calculate_confidence_high") }
    static var howWeCalculateConfidenceMedium: String { string("how_we_calculate_confidence_medium") }
    static var howWeCalculateConfidenceLow: String { string("how_we_calculate_confidence_low") }
    static var howWeCalculateConfidenceUnknown: String { string("how_we_calculate_confidence_unknown") }
    static var howWeCalculateCO2AppliesToVehicle: String { string("how_we_calculate_co2_applies_to_vehicle") }
    static var howWeCalculateBolloHeading: String { string("how_we_calculate_bollo_heading") }
    static func howWeCalculateBolloRegionFormat(_ region: String) -> String {
        format("how_we_calculate_bollo_region_format", region)
    }
    static var howWeCalculateBolloPermanentExempt: String { string("how_we_calculate_bollo_permanent_exempt") }
    static func howWeCalculateBolloEVExemptionActiveFormat(_ years: Int) -> String {
        format("how_we_calculate_bollo_ev_exemption_active_format", years)
    }
    static func howWeCalculateBolloEVAfterExemptionFormat(_ rate: String) -> String {
        format("how_we_calculate_bollo_ev_after_exemption_format", rate)
    }
    static func howWeCalculateBolloEVFormulaFormat(_ years: Int, _ rate: String) -> String {
        format("how_we_calculate_bollo_ev_formula_format", years, rate)
    }
    static var howWeCalculateBolloNotEstimated: String { string("how_we_calculate_bollo_not_estimated") }
    static func howWeCalculateBolloNationalEstimateFormat(_ rate: String) -> String {
        format("how_we_calculate_bollo_national_estimate_format", rate)
    }
    static func howWeCalculateBolloThermalRegionalFormat(_ region: String, _ thresholdKw: String) -> String {
        format("how_we_calculate_bollo_thermal_regional_format", region, thresholdKw)
    }
    static var howWeCalculateBolloThermalCatalog: String { string("how_we_calculate_bollo_thermal_catalog") }
    static var howWeCalculateBolloThermalUnknown: String { string("how_we_calculate_bollo_thermal_unknown") }
    static func howWeCalculateBolloSuperbolloFormat(_ threshold: String, _ rate: String) -> String {
        format("how_we_calculate_bollo_superbollo_format", threshold, rate)
    }
    static func howWeCalculateBolloAmountFormat(_ amount: String) -> String {
        format("how_we_calculate_bollo_amount_format", amount)
    }
    static func howWeCalculateBolloThisYearFormat(_ amount: String) -> String {
        format("how_we_calculate_bollo_this_year_format", amount)
    }
    static var howWeCalculateBolloAmountUnknown: String { string("how_we_calculate_bollo_amount_unknown") }
    static var howWeCalculatePricesHeading: String { string("how_we_calculate_prices_heading") }
    static var howWeCalculatePricesBody: String { string("how_we_calculate_prices_body") }
    static var howWeCalculateCO2Heading: String { string("how_we_calculate_co2_heading") }
    static func howWeCalculateCO2BodyFormat(_ petrol: String, _ diesel: String) -> String {
        format("how_we_calculate_co2_body_format", petrol, diesel)
    }
    static var howWeCalculateOpenEurLex: String { string("how_we_calculate_open_eurlex") }

    static var liveActivityClear: String { string("live_activity_clear") }

    // MARK: - App Intents
    static var intentSimulateDescription: String { string("intent_simulate_description") }
    static var intentOpenVerdictDescription: String { string("intent_open_verdict_description") }

    // MARK: - Input a11y
    static var yearlyKmSliderA11y: String { string("yearly_km_slider_a11y") }
    static var fuelPriceSliderA11y: String { string("fuel_price_slider_a11y") }
    static var electricityPriceSliderA11y: String { string("electricity_price_slider_a11y") }
    static var areaTypePickerA11y: String { string("area_type_picker_a11y") }
    static var homeChargingA11y: String { string("home_charging_a11y") }

    // MARK: - Errors
    static var errorNetworkUnavailable: String { string("error_network_unavailable") }
    static var errorNetworkTimeout: String { string("error_network_timeout") }
    static var errorInvalidURL: String { string("error_invalid_url") }
    static var errorServerError: String { string("error_server_error") }
    static var errorNoDataReceived: String { string("error_no_data_received") }
    static var errorDataCorrupted: String { string("error_data_corrupted") }
    static var errorDataNotFound: String { string("error_data_not_found") }
    static var errorInvalidDataFormat: String { string("error_invalid_data_format") }
    static var errorParsing: String { string("error_parsing") }
    static var errorCatalogLoadFailed: String { string("error_catalog_load_failed") }
    static var errorCatalogParseFailed: String { string("error_catalog_parse_failed") }
    static var errorVehicleNotFound: String { string("error_vehicle_not_found") }
    static var errorCatalogOutOfDate: String { string("error_catalog_out_of_date") }
    static var errorStorageReadFailed: String { string("error_storage_read_failed") }
    static var errorStorageWriteFailed: String { string("error_storage_write_failed") }
    static var errorStorageCorrupted: String { string("error_storage_corrupted") }
    static var errorServiceUnavailable: String { string("error_service_unavailable") }
    static var errorConfiguration: String { string("error_configuration") }
    static var errorFuelPriceFetchFailed: String { string("error_fuel_price_fetch_failed") }
    static var errorElectricityPriceFetchFailed: String { string("error_electricity_price_fetch_failed") }
    static var errorCostServiceUnavailable: String { string("error_cost_service_unavailable") }
    static var errorUnknown: String { string("error_unknown") }
    static var errorTitleGeneral: String { string("error_title_general") }
    static var errorTitleNetwork: String { string("error_title_network") }
    static var errorTitleData: String { string("error_title_data") }
    static var errorTitleCatalog: String { string("error_title_catalog") }
    static var errorTitleValidation: String { string("error_title_validation") }
    static var retry: String { string("retry") }
    static var dismiss: String { string("dismiss") }
    static var suggestionCheckConnection: String { string("suggestion_check_connection") }
    static var suggestionRetryLater: String { string("suggestion_retry_later") }
    static var suggestionSelectAnotherVehicle: String { string("suggestion_select_another_vehicle") }
    static var suggestionReinstallApp: String { string("suggestion_reinstall_app") }
    static var suggestionContactSupport: String { string("suggestion_contact_support") }

    // MARK: - Privacy
    static var privacyPolicyTitle: String { string("privacy_policy_title") }
    static var privacyPolicyUpdated: String { string("privacy_policy_updated") }
    static var privacyPolicyBody: String { string("privacy_policy_body") }
    static var privacyPolicyOpenWeb: String { string("privacy_policy_open_web") }
}
