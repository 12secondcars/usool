import Testing
@testable import UsoolAPI

@Test func moduleNameIsStable() {
    #expect(UsoolAPIModule.name == "UsoolAPI")
}
