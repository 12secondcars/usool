import Testing
@testable import UsoolFeatures

@Test func moduleNameIsStable() {
    #expect(UsoolFeaturesModule.name == "UsoolFeatures")
}
