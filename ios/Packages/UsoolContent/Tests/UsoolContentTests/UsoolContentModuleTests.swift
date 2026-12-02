import Testing
@testable import UsoolContent

@Test func moduleNameIsStable() {
    #expect(UsoolContentModule.name == "UsoolContent")
}
