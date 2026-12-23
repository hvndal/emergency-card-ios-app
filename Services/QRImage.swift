import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

enum QRImage {
    /// Crisp, nearest-neighbour QR at an exact pixel side. Level M error correction survives a phone screenshot
    /// and a small print. Returns nil only if CoreImage fails.
    static func make(text: String, pixelSide: CGFloat) -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let scale = max(1, floor(pixelSide / output.extent.width))
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let context = CIContext(options: [.useSoftwareRenderer: false])
        guard let cg = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg, scale: 1, orientation: .up)
    }
}
