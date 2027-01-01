#if DEBUG
/// Arabic sample text for previews, the catalog and snapshot tests.
/// Copied byte for byte by script from the prototype (Splash, Home, Prayer frames); never typed or edited by hand.
enum PreviewSamples {
    /// prototype/Splash.dc.html
    static let bismillah = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
    /// prototype/Home.dc.html (prayer name on the black card)
    static let asr = "العصر"
    /// prototype/Prayer.dc.html (first Arabic line)
    static let takbir = "ٱللَّهُ أَكْبَرُ"
    /// prototype/Prayer.dc.html (second Arabic block, long: used to check wrapping at AX5)
    static let longVerses = "بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ۝ ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ ۝ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ۝ مَٰلِكِ يَوۡمِ ٱلدِّينِ ۝ إِيَّاكَ نَعۡبُدُ وَإِيَّاكَ نَسۡتَعِينُ ۝ ٱهۡدِنَا ٱلصِّرَٰطَ ٱلۡمُسۡتَقِيمَ ۝ صِرَٰطَ ٱلَّذِينَ أَنۡعَمۡتَ عَلَيۡهِمۡ غَيۡرِ ٱلۡمَغۡضُوبِ عَلَيۡهِمۡ وَلَا ٱلضَّآلِّينَ"

    /// prototype/Lesson.dc.html (the three dimension cards' Arabic, in their order)
    static let termIslam = "إسلام"
    static let termIman = "إيمان"
    static let termIhsan = "إحسان"

    /// content/lessons/3.4.md (the standard school footer, with its Markdown). Copied by script; never edited by hand.
    static let schoolFooter = "This page follows the Maliki school, as *Being Muslim* does. All four are sound. Follow your own school consistently, and ask a teacher of that school when something is unclear."
    /// Neutral placeholder: previews and tests never carry a real school position.
    static let position = "Position text"
}
#endif
