/// The optional picture on the card. It is only a picture choice: the app never asks the owner's age
/// or who the card is for. The adult face is the default; `.none` removes it.
public enum CardFace: String, CaseIterable, Codable, Sendable, Identifiable {
    case adult, kid, none

    public static let standard: CardFace = .adult

    public var id: String { rawValue }

    /// Image name in the app's asset catalog. nil draws nothing.
    public var assetName: String? {
        switch self {
        case .adult: "FaceAdult"
        case .kid: "FaceKid"
        case .none: nil
        }
    }
}
