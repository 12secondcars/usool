import Testing
@testable import UsoolPlatform

@Test func moduleNameIsStable() {
    #expect(UsoolPlatformModule.name == "UsoolPlatform")
}
