import Foundation

/// Single place that reads bundled JSON, so tests (which have no resources of their own) can reach it too.
enum CoreResources {
    static func data(named name: String) throws -> Data {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json") else {
            throw EmergencyCoreError.resourceMissing("\(name).json")
        }
        return try Data(contentsOf: url)
    }
}
