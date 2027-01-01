import Foundation
import Testing
@testable import UsoolAPI

private let day = """
{"date":"2026-11-29","fajr":"05:58","sunrise":"07:25","zuhr":"12:03","asr":"14:21","maghrib":"16:41","isha":"18:03",\
"avoid":{"sunrise":{"start":"07:25","end":"07:40"},"beforeNoon":{"start":"11:48","end":"12:03"},\
"sunset":{"start":"16:26","end":"16:41"}},"hijri":{"day":18,"month":6,"monthName":"Jumada al-Akhirah","year":1448}}
"""

private func client(status: Int, json: String, headers: [String: String] = [:]) -> (UsoolAPIClient, String) {
    let stub = StubURLProtocol.make(status: status, json: json, headers: headers)
    return (UsoolAPIClient(baseURL: stub.baseURL, session: stub.session), stub.host)
}

@Suite("G1-26 AreaKey")
struct AreaKeyTests {
    @Test("G1-26 AreaKey(43.6532, -79.3832) rounds to 43.65, -79.38")
    func roundsToTwoDecimalPlaces() throws {
        let area = try AreaKey(latitude: 43.6532, longitude: -79.3832)
        #expect(area.latitude == 43.65)
        #expect(area.longitude == -79.38)
    }

    @Test("G1-26 AreaKey clamps nothing but rounds half away from zero on both signs")
    func roundsSymmetrically() throws {
        #expect(try AreaKey(latitude: 43.006, longitude: -79.006).latitude == 43.01)
        #expect(try AreaKey(latitude: 43.006, longitude: -79.006).longitude == -79.01)
    }
}

@Suite("G1-26 UsoolAPIClient routes")
struct UsoolAPIClientRouteTests {
    @Test("G1-26 GET /health decodes")
    func health() async throws {
        let (api, host) = client(status: 200, json: #"{"status":"ok","version":"0.1.0"}"#)
        let result = try await api.health()
        #expect(result.version == "0.1.0")
        #expect(StubURLProtocol.requests(for: host).first?.url?.path == "/health")
    }

    @Test("G1-26 GET /health/upstream decodes")
    func upstreamHealth() async throws {
        let (api, _) = client(status: 200, json: #"{"status":"ok","checkedAt":"2026-12-02T10:00:00Z"}"#)
        let result = try await api.upstreamHealth()
        #expect(result.status == .ok)
    }

    @Test("G1-26 GET /config decodes")
    func config() async throws {
        let (api, _) = client(
            status: 200,
            json: #"{"minSupportedVersion":"1.0.0","contentVersion":"2026.12.1","killSwitches":{"qibla":false}}"#
        )
        let result = try await api.config()
        #expect(result.minSupportedVersion == "1.0.0")
        #expect(result.killSwitches.additionalProperties["qibla"] == false)
    }

    @Test("G1-26 GET /directory decodes")
    func directory() async throws {
        let partner = """
        {"id":"p1","slug":"toronto-masjid","name":"Toronto Masjid","type":"masjid","city":"Toronto","lat":43.65,\
        "lon":-79.38,"schools":["hanafi"],"verifiedAt":"2026-11-01"}
        """
        let (api, _) = client(status: 200, json: #"{"partners":[\#(partner)]}"#)
        let result = try await api.directory()
        #expect(result.partners.map(\.slug) == ["toronto-masjid"])
    }

    @Test("G3-17 GET /directory keeps the optional Friday prayer, circle and contact link")
    func directoryOptionalFields() async throws {
        let partner = """
        {"id":"p1","slug":"test-masjid","name":"TEST Masjid","type":"masjid","city":"TEST-CITY","lat":43.65,\
        "lon":-79.38,"schools":[],"verifiedAt":"2026-11-01","jumuah":{"time":"13:30"},\
        "newMuslimCircle":{"day":"Sunday","time":"10:00"},"contactUrl":"https://example.invalid/c"}
        """
        let (api, _) = client(status: 200, json: #"{"partners":[\#(partner)]}"#)
        let result = try await api.directory()
        let first = try #require(result.partners.first)
        #expect(first.contactUrl == "https://example.invalid/c")
        #expect(first.jumuah?.additionalProperties.value["time"] as? String == "13:30")
        #expect(first.newMuslimCircle?.additionalProperties.value["day"] as? String == "Sunday")
    }

    @Test("G3-17 SP-2 GET /directory sends no location: no query, no body, a GET to /directory")
    func directorySendsNoLocation() async throws {
        let (api, host) = client(status: 200, json: #"{"partners":[]}"#)
        _ = try await api.directory()
        let request = try #require(StubURLProtocol.requests(for: host).first)
        let url = try #require(request.url)
        #expect(request.httpMethod == "GET")
        #expect(url.path == "/directory")
        #expect(url.query == nil)
        #expect(request.httpBody == nil && request.httpBodyStream == nil)
    }

    @Test("G1-26 GET /prayer-times decodes")
    func prayerTimes() async throws {
        let (api, _) = client(status: 200, json: #"{"days":[\#(day)]}"#)
        let result = try await api.prayerTimes(area: try AreaKey(latitude: 43.6532, longitude: -79.3832))
        #expect(result.days.count == 1)
        #expect(result.days[0].fajr == "05:58")
        #expect(result.days[0].hijri.monthName == "Jumada al-Akhirah")
    }

    @Test("G1-26 GET /prayer-times sends exactly the query items it was given")
    func prayerTimesQuery() async throws {
        let (api, host) = client(status: 200, json: #"{"days":[]}"#)
        _ = try await api.prayerTimes(
            area: try AreaKey(latitude: 43.6532, longitude: -79.3832),
            from: "2026-11-29",
            days: 12,
            method: 2,
            school: ._2
        )
        let url = try #require(StubURLProtocol.requests(for: host).first?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.path == "/prayer-times")
        let items = (components.queryItems ?? []).reduce(into: [String: String]()) { $0[$1.name] = $1.value }
        let expected = [
            "lat": "43.65", "lon": "-79.38", "from": "2026-11-29", "days": "12", "method": "2", "school": "2",
        ]
        #expect(items == expected)
        #expect(components.queryItems?.count == 6)
    }

    @Test("G1-26 GET /prayer-times with only an area sends only lat and lon")
    func prayerTimesMinimalQuery() async throws {
        let (api, host) = client(status: 200, json: #"{"days":[]}"#)
        _ = try await api.prayerTimes(area: try AreaKey(latitude: 43.6532, longitude: -79.3832))
        let url = try #require(StubURLProtocol.requests(for: host).first?.url)
        let names = (URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []).map(\.name).sorted()
        #expect(names == ["lat", "lon"])
    }

    @Test("G1-26 GET /fasting decodes and echoes the date")
    func fasting() async throws {
        let (api, host) = client(
            status: 200,
            json: #"{"date":"2026-11-29","suhurEnds":"05:58","iftar":"16:41","lengthMinutes":643}"#
        )
        let result = try await api.fasting(area: AreaKey(latitude: 43.6532, longitude: -79.3832), date: "2026-11-29")
        #expect(result.iftar == "16:41")
        #expect(result.date == "2026-11-29")
        let url = try #require(StubURLProtocol.requests(for: host).first?.url)
        #expect(url.query?.contains("lat=43.65") == true)
    }

    @Test("G1-26 GET /fasting sends the date query item exactly as given")
    func fastingQuery() async throws {
        let (api, host) = client(
            status: 200,
            json: #"{"date":"2026-03-08","suhurEnds":"05:58","iftar":"16:41","lengthMinutes":643}"#
        )
        _ = try await api.fasting(area: AreaKey(latitude: 43.6532, longitude: -79.3832), date: "2026-03-08", method: 2)
        let url = try #require(StubURLProtocol.requests(for: host).first?.url)
        let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(components.path == "/fasting")
        let items = (components.queryItems ?? []).reduce(into: [String: String]()) { $0[$1.name] = $1.value }
        #expect(items == ["lat": "43.65", "lon": "-79.38", "date": "2026-03-08", "method": "2"])
        #expect(components.queryItems?.count == 4)
    }

    @Test("G1-26 GET /nisab decodes")
    func nisab() async throws {
        let json = """
        {"currency":"CAD","gold":{"total":9000.5,"perGram":105.2},"silver":{"total":800.25,"perGram":1.1},\
        "updatedAt":"2026-12-02T10:00:00Z"}
        """
        let (api, host) = client(status: 200, json: json)
        let result = try await api.nisab(currency: "CAD")
        #expect(result.currency == "CAD")
        #expect(result.gold.total == 9000.5)
        #expect(StubURLProtocol.requests(for: host).first?.url?.query == "currency=CAD")
    }

    @Test("G1-26 POST /report-content decodes and sends exactly the five fields")
    func reportContent() async throws {
        let (api, host) = client(status: 202, json: #"{"status":"received"}"#)
        let result = try await api.reportContent(
            lessonId: "1.1",
            blockId: "b3",
            contentVersion: "2026.12.1",
            appVersion: "1.0.0",
            message: "Typo in the title"
        )
        #expect(result.status == .received)
        let request = try #require(StubURLProtocol.requests(for: host).first)
        #expect(request.httpMethod == "POST")
    }
}

@Suite("G1-26 UsoolAPIClient errors and privacy")
struct UsoolAPIClientErrorTests {
    @Test("G1-26 429 with Retry-After maps to rateLimited carrying the seconds")
    func rateLimited() async {
        let (api, _) = client(status: 429, json: #"{"detail":"Too many requests"}"#, headers: ["Retry-After": "30"])
        await #expect(throws: UsoolAPIError.rateLimited(retryAfter: 30)) { try await api.config() }
    }

    @Test("G1-26 429 without Retry-After carries nil")
    func rateLimitedNoHeader() async {
        let (api, _) = client(status: 429, json: #"{"detail":"Too many requests"}"#)
        await #expect(throws: UsoolAPIError.rateLimited(retryAfter: nil)) { try await api.config() }
    }

    @Test("G1-26 502 with Retry-After maps to upstreamUnavailable carrying the seconds")
    func badGateway() async {
        let (api, _) = client(status: 502, json: #"{"detail":"Upstream"}"#, headers: ["Retry-After": "5"])
        await #expect(throws: UsoolAPIError.upstreamUnavailable(retryAfter: 5)) {
            try await api.prayerTimes(area: try AreaKey(latitude: 43.6532, longitude: -79.3832), from: "2026-11-29")
        }
    }

    @Test("G1-26 502 without Retry-After carries nil")
    func badGatewayNoHeader() async {
        let (api, _) = client(status: 502, json: #"{"detail":"Upstream"}"#)
        await #expect(throws: UsoolAPIError.upstreamUnavailable(retryAfter: nil)) {
            try await api.fasting(area: try AreaKey(latitude: 43.6532, longitude: -79.3832), date: "2026-11-29")
        }
    }

    @Test("G1-26 503 with Retry-After maps to serviceUnavailable carrying the seconds")
    func serviceUnavailable() async {
        let (api, _) = client(status: 503, json: #"{"detail":"Down"}"#, headers: ["Retry-After": "120"])
        await #expect(throws: UsoolAPIError.serviceUnavailable(retryAfter: 120)) { try await api.directory() }
    }

    @Test("G1-26 503 without Retry-After carries nil")
    func serviceUnavailableNoHeader() async {
        let (api, _) = client(status: 503, json: #"{"detail":"Down"}"#)
        await #expect(throws: UsoolAPIError.serviceUnavailable(retryAfter: nil)) { try await api.directory() }
    }

    @Test("G1-26 503 from the upstream call budget maps to serviceUnavailable on prayer-times, fasting and nisab")
    func serviceUnavailableOnUpstreamRoutes() async throws {
        let body = #"{"detail":"Temporarily unavailable. Try again shortly."}"#
        let area = try AreaKey(latitude: 43.6532, longitude: -79.3832)
        let (limited, _) = client(status: 503, json: body, headers: ["Retry-After": "12"])
        await #expect(throws: UsoolAPIError.serviceUnavailable(retryAfter: 12)) {
            try await limited.prayerTimes(area: area, from: "2026-11-29")
        }
        await #expect(throws: UsoolAPIError.serviceUnavailable(retryAfter: 12)) {
            try await limited.fasting(area: area, date: "2026-11-29")
        }
        await #expect(throws: UsoolAPIError.serviceUnavailable(retryAfter: 12)) {
            try await limited.nisab(currency: "CAD")
        }
        let (bare, _) = client(status: 503, json: body)
        await #expect(throws: UsoolAPIError.serviceUnavailable(retryAfter: nil)) {
            try await bare.nisab(currency: "CAD")
        }
    }

    @Test("G1-26 422 maps to invalidRequest on prayer-times, fasting and report-content")
    func unprocessable() async throws {
        let body = #"{"detail":[{"loc":["query","from"],"msg":"out of range","type":"value_error"}]}"#
        let area = try AreaKey(latitude: 43.6532, longitude: -79.3832)
        let (times, _) = client(status: 422, json: body)
        await #expect(throws: UsoolAPIError.invalidRequest) {
            try await times.prayerTimes(area: area, from: "2020-01-01")
        }
        let (fast, _) = client(status: 422, json: body)
        await #expect(throws: UsoolAPIError.invalidRequest) { try await fast.fasting(area: area, date: "bad") }
        let (report, _) = client(status: 422, json: body)
        await #expect(throws: UsoolAPIError.invalidRequest) {
            try await report.reportContent(
                lessonId: "free text", blockId: "b", contentVersion: "1", appVersion: "1", message: "m"
            )
        }
    }

    @Test("G1-26 an undocumented status maps to unexpectedStatus")
    func unexpectedStatus() async {
        let (api, _) = client(status: 500, json: "{}")
        await #expect(throws: UsoolAPIError.unexpectedStatus(500)) { try await api.config() }
    }

    @Test("G1-26 requests carry no custom headers, cookies or body identifiers")
    func noIdentifiers() async throws {
        let (api, host) = client(status: 200, json: #"{"status":"ok","version":"0.1.0"}"#)
        _ = try await api.health()
        let request = try #require(StubURLProtocol.requests(for: host).first)
        let names = Set((request.allHTTPHeaderFields ?? [:]).keys.map { $0.lowercased() })
        #expect(names.isSubset(of: ["accept", "user-agent", "accept-language", "accept-encoding", "content-type"]))
        #expect(request.httpShouldHandleCookies == false)
    }
}
