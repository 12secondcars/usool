import Testing
@testable import UsoolDomain

@Test func moduleNameIsStable() {
    #expect(UsoolDomainModule.name == "UsoolDomain")
}
