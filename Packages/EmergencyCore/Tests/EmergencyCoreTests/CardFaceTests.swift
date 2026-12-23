import Testing
@testable import EmergencyCore

@Suite struct CardFaceTests {
    @Test func adultIsTheDefaultAndNoneDrawsNothing() {
        #expect(CardFace.standard == .adult)
        #expect(CardFace.none.assetName == nil)
        #expect(CardFace.adult.assetName == "FaceAdult" && CardFace.kid.assetName == "FaceKid")
    }
}
