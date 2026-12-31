import UsoolDomain

/// Every word Welcome shows, from the app catalog's `welcome.*` keys (docs/09 §7.2). The Bismillah is the
/// Opening's own string (`opening.bismillah`), so the Arabic is stored once.
struct WelcomeContent: Equatable {
    struct StartOption: Equatable, Identifiable {
        let id: PathProgress.StartPoint
        let label: String
        let sub: String
    }

    struct School: Equatable, Identifiable {
        let id: SchoolOfLaw
        let label: String
    }

    let wordmark = OpeningContent.appName
    let bismillah: String
    let bismillahMeaning: String
    let title: String
    let body: String
    let startQuestion: String
    let startOptions: [StartOption]
    let schoolQuestion: String
    let whatsThis: String
    let schools: [School]
    let intention: String
    let intentionPlaceholder: String
    let intentionPrivacy: String
    let cta: String
    let next: String
    let back: String
    private let stepTemplate: String
    private let notes: [SchoolOfLaw: String]

    init(copy: AppCopy) {
        bismillah = copy("opening.bismillah")
        bismillahMeaning = copy("welcome.bismillahMeaning")
        title = copy("welcome.title")
        body = copy("welcome.body")
        startQuestion = copy("welcome.startQuestion")
        startOptions = PathProgress.StartPoint.allCases.map {
            let key = "welcome.startQuestion.\($0.rawValue)"
            return StartOption(id: $0, label: copy("\(key).label"), sub: copy("\(key).sub"))
        }
        schoolQuestion = copy("welcome.schoolQuestion")
        whatsThis = copy("welcome.whatsThis")
        let schools = SchoolOfLaw.allCases.map { School(id: $0, label: copy("welcome.school.\($0.rawValue)")) }
        self.schools = schools
        notes = Dictionary(uniqueKeysWithValues: schools.map { school in
            switch school.id {
            case .unsure, .maliki: (school.id, copy("welcome.schoolNote.\(school.id.rawValue)"))
            case .hanafi, .shafii, .hanbali: (school.id, copy("welcome.schoolNote.other", ["School": school.label]))
            }
        })
        intention = copy("welcome.intention")
        intentionPlaceholder = copy("welcome.intentionPlaceholder")
        intentionPrivacy = copy("welcome.intentionPrivacy")
        cta = copy("welcome.cta")
        next = copy("welcome.next")
        back = copy("welcome.back")
        stepTemplate = copy("welcome.stepLabel")
    }

    func stepLabel(_ step: Int) -> String {
        stepTemplate.replacingOccurrences(of: "{n}", with: String(step))
    }

    func schoolNote(for school: SchoolOfLaw) -> String { notes[school] ?? "" }
}
