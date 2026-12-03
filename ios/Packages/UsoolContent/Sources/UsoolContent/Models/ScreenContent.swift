import Foundation

// Content for screens that are not lessons: the tour, Heart and Schools compared.

// MARK: - Tour

public struct TourFile: Codable, Hashable, Sendable {
    public let profiles: [TourProfile]
    public let stops: [TourStop]

    enum CodingKeys: String, CodingKey, CaseIterable { case profiles, stops }
}

extension TourFile {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        profiles = try keys.decode([TourProfile].self, forKey: .profiles)
        stops = try keys.decode([TourStop].self, forKey: .stops)
    }
}

/// One tour profile, with the prototype's field names (TourBody `PROFILES`).
public struct TourProfile: Codable, Hashable, Sendable, Identifiable {
    public let id: StartPoint
    public let introKicker: String
    public let introTag: String
    public let introBody: String
    public let contKicker: String
    public let contTitle: String
    public let contPct: Int
    public let ess: Bool
    public let stageNum: String
    public let stageTitle: String
    public let stagePct: Int
    public let firstDone: Bool
    public let row1: String
    public let row2: String
    public let essTag: Bool
    public let pathTip: String
    public let finishBody: String
    public let startLabel: String
    public let starts: [TourStart]

    enum CodingKeys: String, CodingKey, CaseIterable {
        case id, introKicker, introTag, introBody, contKicker, contTitle, contPct, ess, stageNum, stageTitle
        case stagePct, firstDone, row1, row2, essTag, pathTip, finishBody, startLabel, starts
    }
}

extension TourProfile {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        id = try keys.decode(StartPoint.self, forKey: .id)
        introKicker = try keys.nonEmpty(.introKicker)
        introTag = try keys.nonEmpty(.introTag)
        introBody = try keys.nonEmpty(.introBody)
        contKicker = try keys.nonEmpty(.contKicker)
        contTitle = try keys.nonEmpty(.contTitle)
        contPct = try keys.decode(Int.self, forKey: .contPct)
        ess = try keys.decode(Bool.self, forKey: .ess)
        stageNum = try keys.nonEmpty(.stageNum)
        stageTitle = try keys.nonEmpty(.stageTitle)
        stagePct = try keys.decode(Int.self, forKey: .stagePct)
        firstDone = try keys.decode(Bool.self, forKey: .firstDone)
        row1 = try keys.nonEmpty(.row1)
        row2 = try keys.nonEmpty(.row2)
        essTag = try keys.decode(Bool.self, forKey: .essTag)
        pathTip = try keys.nonEmpty(.pathTip)
        finishBody = try keys.nonEmpty(.finishBody)
        startLabel = try keys.nonEmpty(.startLabel)
        starts = try keys.list(TourStart.self, .starts, minCount: 1)
    }
}

public struct TourStart: Codable, Hashable, Sendable {
    public let route: String
    public let title: String

    enum CodingKeys: String, CodingKey, CaseIterable { case route, title }
}

extension TourStart {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        route = try keys.nonEmpty(.route)
        title = try keys.nonEmpty(.title)
    }
}

/// A tour stop. `{profile.<field>}` in a string stands for the profile's value; `{lessonCount}` is derived
/// from the pack.
public struct TourStop: Codable, Hashable, Sendable {
    public let key: String
    public let tab: String
    public let kicker: String
    public let title: String
    public let body: String
    public let tips: [String]

    enum CodingKeys: String, CodingKey, CaseIterable { case key, tab, kicker, title, body, tips }
}

extension TourStop {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        key = try keys.nonEmpty(.key)
        tab = try keys.decode(String.self, forKey: .tab)
        kicker = try keys.nonEmpty(.kicker)
        title = try keys.nonEmpty(.title)
        body = try keys.nonEmpty(.body)
        tips = try keys.nonEmptyStrings(.tips)
    }
}

// MARK: - Heart

public struct HeartFile: Codable, Hashable, Sendable {
    public let kicker: String
    public let title: String
    public let intro: String
    public let statesKicker: String
    public let statesTitle: String
    public let statesIntro: String
    public let states: [HeartState]
    public let vices: HeartSection
    public let virtues: HeartSection
    public let character: HeartSection
    public let link: LinkBlock

    enum CodingKeys: String, CodingKey, CaseIterable {
        case kicker, title, intro, statesKicker, statesTitle, statesIntro, states, vices, virtues, character, link
    }
}

extension HeartFile {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        kicker = try keys.nonEmpty(.kicker)
        title = try keys.nonEmpty(.title)
        intro = try keys.nonEmpty(.intro)
        statesKicker = try keys.nonEmpty(.statesKicker)
        statesTitle = try keys.nonEmpty(.statesTitle)
        statesIntro = try keys.nonEmpty(.statesIntro)
        states = try keys.decode([HeartState].self, forKey: .states)
        vices = try keys.decode(HeartSection.self, forKey: .vices)
        virtues = try keys.decode(HeartSection.self, forKey: .virtues)
        character = try keys.decode(HeartSection.self, forKey: .character)
        link = try keys.decode(LinkBlock.self, forKey: .link)
    }
}

public struct HeartSection: Codable, Hashable, Sendable {
    public let kicker: String
    public let title: String
    public let intro: String
    public let items: [HeartItem]

    enum CodingKeys: String, CodingKey, CaseIterable { case kicker, title, intro, items }
}

extension HeartSection {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        kicker = try keys.nonEmpty(.kicker)
        title = try keys.nonEmpty(.title)
        intro = try keys.nonEmpty(.intro)
        items = try keys.decode([HeartItem].self, forKey: .items)
    }
}

public struct HeartItem: Codable, Hashable, Sendable {
    public let name: String
    public let gloss: String?
    public let text: String
    public let remedy: String?

    enum CodingKeys: String, CodingKey, CaseIterable { case name, gloss, text, remedy }
}

extension HeartItem {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        name = try keys.nonEmpty(.name)
        gloss = try keys.decodeIfPresent(String.self, forKey: .gloss)
        text = try keys.nonEmpty(.text)
        remedy = try keys.decodeIfPresent(String.self, forKey: .remedy)
    }
}

/// A state of the heart with the reviewed words for it.
public struct HeartState: Codable, Hashable, Sendable {
    public let when: String
    public let title: String
    public let text: String
    public let arabic: String
    public let translit: String
    public let english: String

    enum CodingKeys: String, CodingKey, CaseIterable {
        case when, title, text, translit
        case arabic = "ar"
        case english = "en"
    }
}

extension HeartState {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        when = try keys.nonEmpty(.when)
        title = try keys.nonEmpty(.title)
        text = try keys.nonEmpty(.text)
        arabic = try keys.nonEmpty(.arabic)
        translit = try keys.nonEmpty(.translit)
        english = try keys.nonEmpty(.english)
    }
}

// MARK: - Schools compared

public struct SchoolsComparedFile: Codable, Hashable, Sendable {
    public let parts: [ComparePart]

    enum CodingKeys: String, CodingKey, CaseIterable { case parts }
}

extension SchoolsComparedFile {
    public init(from decoder: any Decoder) throws {
        parts = try decoder.strictContainer(keyedBy: CodingKeys.self).decode([ComparePart].self, forKey: .parts)
    }
}

public struct ComparePart: Codable, Hashable, Sendable {
    public let part: Int
    public let kicker: String
    public let title: String
    public let intro: String
    public let groups: [CompareGroup]
    public let footer: String
    public let link: LinkBlock

    enum CodingKeys: String, CodingKey, CaseIterable { case part, kicker, title, intro, groups, footer, link }
}

extension ComparePart {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        part = try keys.integer(.part, min: 1)
        kicker = try keys.nonEmpty(.kicker)
        title = try keys.nonEmpty(.title)
        intro = try keys.nonEmpty(.intro)
        groups = try keys.decode([CompareGroup].self, forKey: .groups)
        footer = try keys.nonEmpty(.footer)
        link = try keys.decode(LinkBlock.self, forKey: .link)
    }
}

public struct CompareGroup: Codable, Hashable, Sendable {
    public let title: String
    public let issues: [CompareIssue]

    enum CodingKeys: String, CodingKey, CaseIterable { case title, issues }
}

extension CompareGroup {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        title = try keys.nonEmpty(.title)
        issues = try keys.decode([CompareIssue].self, forKey: .issues)
    }
}

public struct CompareIssue: Codable, Hashable, Sendable {
    public let topic: String
    public let rows: [SchoolDiffRow]

    enum CodingKeys: String, CodingKey, CaseIterable { case topic, rows }
}

extension CompareIssue {
    public init(from decoder: any Decoder) throws {
        let keys = try decoder.strictContainer(keyedBy: CodingKeys.self)
        topic = try keys.nonEmpty(.topic)
        rows = try keys.list(SchoolDiffRow.self, .rows, minCount: 1)
    }
}

extension TourFile: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "TourFile" }
extension TourProfile: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "TourProfile" }
extension TourStart: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "TourStart" }
extension TourStop: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "TourStop" }
extension HeartFile: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "HeartFile" }
extension HeartSection: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "HeartSection" }
extension HeartItem: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "HeartItem" }
extension HeartState: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "HeartState" }
extension SchoolsComparedFile: SchemaMirror {
    typealias Keys = CodingKeys
    static let schemaName = "SchoolsComparedFile"
}
extension ComparePart: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "ComparePart" }
extension CompareGroup: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "CompareGroup" }
extension CompareIssue: SchemaMirror { typealias Keys = CodingKeys; static let schemaName = "CompareIssue" }
