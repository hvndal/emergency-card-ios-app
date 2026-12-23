import Foundation

public enum EmergencyService: String, Codable, Sendable, CaseIterable {
    case ambulance, police, fire, general
}

/// Services that share one number are shown together, e.g. Japan: 119 ambulance(+fire), 110 police.
public struct NumberGroup: Sendable, Hashable {
    public let number: String
    public let services: [EmergencyService]
}

public struct CountryNumbers: Codable, Sendable, Hashable, Identifiable {
    public let code: String
    public let name: String
    public let ambulance: String?
    public let police: String?
    public let fire: String?
    public let general: String?
    public var id: String { code }

    public func number(for service: EmergencyService) -> String? {
        switch service {
        case .ambulance: ambulance
        case .police: police
        case .fire: fire
        case .general: general
        }
    }

    /// Header stamp, in order of what a bystander needs first: ambulance, police, (fire).
    /// Falls back to the general number if nothing else is known.
    public func headerGroups(includeFire: Bool = false) -> [NumberGroup] {
        var order: [EmergencyService] = [.ambulance, .police]
        if includeFire { order.append(.fire) }
        var groups: [NumberGroup] = []
        for service in order {
            guard let n = number(for: service) else { continue }
            if let i = groups.firstIndex(where: { $0.number == n }) {
                groups[i] = NumberGroup(number: n, services: groups[i].services + [service])
            } else {
                groups.append(NumberGroup(number: n, services: [service]))
            }
        }
        if groups.isEmpty, let g = general {
            groups = [NumberGroup(number: g, services: [.general])]
        }
        return groups
    }
}

struct NumbersDataset: Codable, Sendable {
    let schemaVersion: Int
    let reviewStatus: String
    let verifiedOn: String?
    let countries: [CountryNumbers]
}

public struct EmergencyNumberDirectory: Sendable {
    private let byCode: [String: CountryNumbers]
    public let reviewStatus: String
    public var count: Int { byCode.count }
    public var allCountries: [CountryNumbers] { byCode.values.sorted { $0.name < $1.name } }

    public init(countries: [CountryNumbers], reviewStatus: String = "unreviewed") {
        self.byCode = Dictionary(countries.map { ($0.code, $0) }, uniquingKeysWith: { _, last in last })
        self.reviewStatus = reviewStatus
    }

    public init(data: Data) throws {
        let set = try JSONDecoder().decode(NumbersDataset.self, from: data)
        self.init(countries: set.countries, reviewStatus: set.reviewStatus)
    }

    public static func bundled() throws -> EmergencyNumberDirectory {
        try EmergencyNumberDirectory(data: CoreResources.data(named: "emergency_numbers"))
    }

    /// Accepts "JP", "jp", "en_JP", "en-JP". "UK" is treated as "GB". Unknown region -> nil (never guess).
    public func numbers(forRegion region: String) -> CountryNumbers? {
        byCode[Self.canonicalRegion(region)]
    }

    public func headerGroups(forRegion region: String, includeFire: Bool = false) -> [NumberGroup] {
        numbers(forRegion: region)?.headerGroups(includeFire: includeFire) ?? []
    }

    static func canonicalRegion(_ raw: String) -> String {
        let last = raw.split(whereSeparator: { $0 == "-" || $0 == "_" }).last.map(String.init) ?? raw
        let upper = last.uppercased()
        return upper == "UK" ? "GB" : upper
    }
}
