import Testing
@testable import UsoolData

@Test func moduleNameIsStable() {
    #expect(UsoolDataModule.name == "UsoolData")
}
