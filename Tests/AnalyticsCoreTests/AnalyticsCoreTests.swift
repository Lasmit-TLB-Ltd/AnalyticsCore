import Testing
import Foundation
import Mixpanel
@testable import AnalyticsCore

/// Helper to clear UserDefaults and ensure synchronization for tests
func clearExperimentDefaults(_ key: String) {
    UserDefaults.standard.removeObject(forKey: key)
    UserDefaults.standard.synchronize()
}

@Test func testOSVersionUserProperty() async throws {
    let property = SystemUserProperty.osVersion(18)

    #expect(property.name == "os_version_major")
    #expect(property.value as? Int == 18)
}

@Test func testOSVersionUserPropertyWithDifferentVersion() async throws {
    let property = SystemUserProperty.osVersion(17)

    #expect(property.name == "os_version_major")
    #expect(property.value as? Int == 17)
}

// MARK: - Version Parsing Tests

@Test func testParseMajorVersionStandard() async throws {
    #expect(AnalyticsManager.parseMajorVersion(from: "18.5") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "17.6.1") == 17)
    #expect(AnalyticsManager.parseMajorVersion(from: "16.7.12") == 16)
}

@Test func testParseMajorVersioniOS26Versions() async throws {
    #expect(AnalyticsManager.parseMajorVersion(from: "26.0.1") == 26)
    #expect(AnalyticsManager.parseMajorVersion(from: "26.1") == 26)
    #expect(AnalyticsManager.parseMajorVersion(from: "26.0") == 26)
}

@Test func testParseMajorVersioniOS18Versions() async throws {
    #expect(AnalyticsManager.parseMajorVersion(from: "18.6.2") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.7.1") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.6") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.7") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.1.1") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.4.1") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.3.2") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.6.1") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.1") == 18)
    #expect(AnalyticsManager.parseMajorVersion(from: "18.3.1") == 18)
}

@Test func testParseMajorVersionNeverReturnsZero() async throws {
    // Test all provided version strings - none should return nil or 0
    let versions = [
        "26.0.1", "18.6.2", "18.7.1", "26.1", "26.0",
        "18.5", "18.6", "18.7", "17.6.1", "16.7.12",
        "18.1.1", "18.4.1", "18.3.2", "18.6.1", "18.1", "18.3.1"
    ]

    for version in versions {
        let result = AnalyticsManager.parseMajorVersion(from: version)
        #expect(result != nil, "Version \(version) should not return nil")
        #expect(result! > 0, "Version \(version) should return a positive number, got \(result!)")
    }
}

@Test func testParseMajorVersionEdgeCases() async throws {
    // Empty string should return nil
    #expect(AnalyticsManager.parseMajorVersion(from: "") == nil)

    // Invalid string should return nil
    #expect(AnalyticsManager.parseMajorVersion(from: "invalid") == nil)

    // Zero version should return nil
    #expect(AnalyticsManager.parseMajorVersion(from: "0.0.0") == nil)

    // Single digit should work
    #expect(AnalyticsManager.parseMajorVersion(from: "9") == 9)
}

// MARK: - Experiment Tests

enum TestExperiments: String {
    case testFeature
    case anotherFeature
    case thirdFeature
}

@Test func testExperimentBasicCreation() async throws {
    // Clear any previous test data
    clearExperimentDefaults("Experiment_testFeature")

    let experiment = Experiment(name: TestExperiments.testFeature)

    #expect(experiment.name == TestExperiments.testFeature)
    #expect(experiment.variant == .control || experiment.variant == .change)
}

@Test func testExperimentVariantPersistence() async throws {
    // Clear any previous test data
    clearExperimentDefaults("Experiment_anotherFeature")

    // Create first experiment instance
    let experiment1 = Experiment(name: TestExperiments.anotherFeature)
    let firstVariant = experiment1.variant

    // Create second experiment instance with same name
    let experiment2 = Experiment(name: TestExperiments.anotherFeature)
    let secondVariant = experiment2.variant

    // Should have the same variant
    #expect(firstVariant == secondVariant)
}

@Test func testExperimentManualVariantControl() async throws {
    // Clear any previous test data
    clearExperimentDefaults("Experiment_thirdFeature")

    // Create experiment with explicit control variant
    let experiment = Experiment(name: TestExperiments.thirdFeature, variant: .control)

    #expect(experiment.variant == .control)
    #expect(experiment.doNewThing == false)
}

@Test func testExperimentManualVariantChange() async throws {
    // Clear any previous test data
    clearExperimentDefaults("Experiment_thirdFeature")

    // Create experiment with explicit change variant
    let experiment = Experiment(name: TestExperiments.thirdFeature, variant: .change)

    #expect(experiment.variant == .change)
    #expect(experiment.doNewThing == true)
}

@Test func testExperimentManualVariantPersists() async throws {
    // Clear any previous test data
    clearExperimentDefaults("Experiment_thirdFeature")

    // Set explicit variant
    _ = Experiment(name: TestExperiments.thirdFeature, variant: .control)

    // Create new instance without specifying variant
    let experiment2 = Experiment(name: TestExperiments.thirdFeature)

    // Should use the persisted variant
    #expect(experiment2.variant == .control)
}

@Test func testExperimentDoNewThingProperty() async throws {
    let controlExperiment = Experiment(name: TestExperiments.testFeature, variant: .control)
    let changeExperiment = Experiment(name: TestExperiments.testFeature, variant: .change)

    #expect(controlExperiment.doNewThing == false)
    #expect(changeExperiment.doNewThing == true)
}

@Test func testExperimentDescription() async throws {
    let experiment = Experiment(name: TestExperiments.testFeature, variant: .control)

    #expect(experiment.description == "testFeature: control")
}

@Test func testMultipleExperimentsIndependent() async throws {
    // Clear any previous test data
    clearExperimentDefaults("Experiment_testFeature")
    clearExperimentDefaults("Experiment_anotherFeature")

    // Create two different experiments
    let experiment1 = Experiment(name: TestExperiments.testFeature, variant: .control)
    let experiment2 = Experiment(name: TestExperiments.anotherFeature, variant: .change)

    // They should maintain independent variants
    #expect(experiment1.variant == .control)
    #expect(experiment2.variant == .change)
}

// MARK: - Event Property Tests

@Test func testEventPropertiesArePreserved() async throws {
    // Create an event with various property types
    let testProperties: [String: Any] = [
        "string_prop": "test_value",
        "int_prop": 42,
        "bool_prop": true,
        "double_prop": 3.14
    ]

    let event = FeatureUseEvent(title: "test_feature", properties: testProperties)

    // Verify properties are preserved
    #expect(event.properties != nil)
    #expect(event.properties?["string_prop"] as? String == "test_value")
    #expect(event.properties?["int_prop"] as? Int == 42)
    #expect(event.properties?["bool_prop"] as? Bool == true)
    #expect(event.properties?["double_prop"] as? Double == 3.14)
}

@Test func testEventPropertiesCanBeNil() async throws {
    let event = FeatureUseEvent(title: "test_feature", properties: nil)

    #expect(event.properties == nil)
}

@Test func testEventPropertiesWithEmptyDictionary() async throws {
    let event = FeatureUseEvent(title: "test_feature", properties: [:])

    #expect(event.properties != nil)
    #expect(event.properties?.isEmpty == true)
}

@Test func testPropertyConversionToMixpanelType() async throws {
    // Test that common types can be converted to MixpanelType
    let testProperties: [String: Any] = [
        "string": "value",
        "int": 123,
        "double": 45.67,
        "bool": true,
        "date": Date(),
        "url": URL(string: "https://example.com")!,
        "array": ["a", "b", "c"],
        "dict": ["key": "value"]
    ]

    // Simulate what AnalyticsManager does - convert [String: Any] to [String: MixpanelType]
    let converted = testProperties.compactMapValues { $0 as? MixpanelType }

    // All common types should convert successfully
    #expect(converted.count == testProperties.count, "All properties should be convertible to MixpanelType")
    #expect(converted["string"] as! String == "value")
    #expect(converted["int"] as! Int == 123)
    #expect(converted["double"] as! Double == 45.67)
    #expect(converted["bool"] as! Bool == true)
    #expect(converted["date"] != nil)
    #expect(converted["url"] as! URL == URL(string: "https://example.com")!)
    #expect(converted["array"] as! Array == ["a", "b", "c"])
    #expect(converted["dict"] as! Dictionary == ["key": "value"])
}

// MARK: - Platform-Specific Tests

@Test func testWatchOSPlatformCompilation() async throws {
    #if os(watchOS)
    // This test only runs on watchOS
    // Verify that paywall events on watchOS don't trigger source warnings
    // (as noted in CLAUDE.md, watchOS doesn't warn about missing source)
    let event = PaywallEvent(type: .showSalesScreen, source: nil)
    #expect(event.name == "[Paywall] Shown")
    #elseif os(iOS)
    // This runs on iOS
    let event = PaywallEvent(type: .showSalesScreen, source: "test")
    #expect(event.name == "[Paywall] Shown")
    #else
    // This runs on macOS during swift test
    #expect(true, "Running on macOS host")
    #endif
}

// MARK: - Paywall Event Tests

@Test func testPaywallEventOmitsOfferingWhenNotSet() async throws {
    let event = PaywallEvent(type: .showSalesScreen, source: "Settings")

    #expect(event.properties?["offering"] == nil)
    #expect(event.properties?["source"] as? String == "Settings")
}

@Test func testPaywallEventIncludesOfferingWhenSet() async throws {
    let event = PaywallEvent(type: .showSalesScreen, source: "Settings", offering: "onboarding_promotion")

    #expect(event.properties?["offering"] as? String == "onboarding_promotion")
}

@Test func testPaywallEventCarriesOfferingOnPurchaseEvents() async throws {
    let event = PaywallEvent(type: .purchaseCompleted, source: "Settings", period: "year", offering: "onboarding_promotion")

    #expect(event.properties?["offering"] as? String == "onboarding_promotion")
    #expect(event.properties?["period"] as? String == "year")
}

@Test func testPaywallEventCancelledCarriesPeriodAndExtra() async throws {
    let event = PaywallEvent(type: .purchaseCancelled, source: "Onboarding", period: "year", extra: ["via": "button", "trial_offered": true])

    #expect(event.name == "[Paywall] Purchase Cancelled")
    #expect(event.properties?["period"] as? String == "year")
    #expect(event.properties?["via"] as? String == "button")
    #expect(event.properties?["trial_offered"] as? Bool == true)
    #expect(event.properties?["source"] as? String == "Onboarding")
}

// MARK: - Screenshot Event Tests

@Test func testScreenshotEventName() async throws {
    let event = ScreenshotEvent()
    #expect(event.name == "[Screenshot]")
}

@Test func testScreenshotEventHasNoProperties() async throws {
    let event = ScreenshotEvent()
    #expect(event.properties == nil)
}

// MARK: - Simulator Opt-Out Tests

@Test func testSetupOptsOutOnSimulatorOnly() async throws {
    AnalyticsManager.setup(apiKey: "test", trackScreenshots: false)
    try await Task.sleep(for: .milliseconds(500)) // optOutTracking sets the status on the tracking queue
#if targetEnvironment(simulator)
    #expect(Mixpanel.mainInstance().hasOptedOutTracking())
#else
    #expect(!Mixpanel.mainInstance().hasOptedOutTracking())
#endif
}

// MARK: - Apple Ads Attribution Tests

private func appleAdsProperties(_ json: String) throws -> [String: String] {
    let payload = try JSONDecoder().decode(AppleAdsPayload.self, from: Data(json.utf8))
    return payload.properties.mapValues { "\($0)" }
}

@Test func testAppleAdsTestPayloadGivesSixProperties() throws {
    let json = #"{"attribution":true,"orgId":1234567890,"campaignId":1234567890,"conversionType":"Download","clickDate":"2020-04-08T17:17Z","claimType":"Click","adGroupId":1234567890,"countryOrRegion":"US","keywordId":123222,"adId":542317136,"supplyPlacement":"APPSTORE_SEARCH_RESULTS"}"#
    let payload = try JSONDecoder().decode(AppleAdsPayload.self, from: Data(json.utf8))
    #expect(payload.properties["apple_ads_attributed"] as? Bool == true)
    #expect(payload.overwritesProfile)
    #expect(try appleAdsProperties(json) == [
        "apple_ads_attributed": "true",
        "apple_ads_campaign_id": "1234567890",
        "apple_ads_ad_group_id": "1234567890",
        "apple_ads_keyword_id": "123222",
        "apple_ads_claim_type": "Click",
        "apple_ads_conversion_type": "Download",
    ])
}

@Test func testAppleAdsUnattributedGivesOnlyAttributedFalse() throws {
    let payload = try JSONDecoder().decode(AppleAdsPayload.self, from: Data(#"{"attribution":false}"#.utf8))
    #expect(payload.properties.count == 1)
    #expect(payload.properties["apple_ads_attributed"] as? Bool == false)
    #expect(!payload.overwritesProfile)
}

@Test func testAppleAdsStepOnlyFinalAnswersSetTheFlag() {
    #expect(AppleAdsStep.after(status: 200, attempt: 1) == .done)
    #expect(AppleAdsStep.after(status: 400, attempt: 1) == .done)
    #expect(AppleAdsStep.after(status: 404, attempt: 1) == .retry)
    #expect(AppleAdsStep.after(status: 404, attempt: 2) == .retry)
    #expect(AppleAdsStep.after(status: 404, attempt: 3) == .done)
    for (status, attempt) in [(500, 1), (503, 1), (429, 2), (403, 1)] {
        #expect(AppleAdsStep.after(status: status, attempt: attempt) == .tryNextLaunch)
    }
}
