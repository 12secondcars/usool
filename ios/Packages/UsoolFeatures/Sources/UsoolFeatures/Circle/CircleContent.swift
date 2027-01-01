import Foundation
import UsoolUI

/// Circle's words (PRD §6.16): the catalog's `circle.*` keys (docs/09 §7.8, from frame 11) and the Circle empty
/// states of §7.7.
struct CircleContent {
    let title: String
    let back: String
    let intro: String
    let mentorTitle: String
    let mentorBody: String
    let mentorFind: String
    private let mentorAskTemplate: String
    let nearYouTitle: String
    let jumuah: String
    let circle: String
    let noLocationTitle: String
    let noLocationBody: String
    let noLocationAction: String
    let noPartnersTitle: String
    let noPartnersBody: String
    let noPartnersFriday: String

    init(copy: AppCopy) {
        title = copy("circle.title")
        back = copy("circle.back")
        intro = copy("circle.intro")
        mentorTitle = copy("empty.mentor.title")
        mentorBody = copy("empty.mentor.body")
        mentorFind = copy("circle.mentor.find")
        mentorAskTemplate = copy("circle.mentor.ask")
        nearYouTitle = copy("circle.nearYou.title")
        jumuah = copy("circle.nearYou.jumuah")
        circle = copy("circle.nearYou.circle")
        noLocationTitle = copy("empty.circleNoLocation.title")
        noLocationBody = copy("empty.circleNoLocation.body")
        noLocationAction = copy("empty.circleNoLocation.action")
        noPartnersTitle = copy("empty.circleNoPartners.title")
        noPartnersBody = copy("empty.circleNoPartners.body")
        noPartnersFriday = copy("circle.noPartners.friday")
    }

    /// "Ask {partner} for a mentor".
    func mentorAsk(_ partner: String) -> String {
        mentorAskTemplate.replacingOccurrences(of: "{partner}", with: partner)
    }

    func title(of kind: NearYouList.RowKind) -> String {
        switch kind {
        case .fridayPrayer: jumuah
        case .newMuslimCircle: circle
        }
    }
}
