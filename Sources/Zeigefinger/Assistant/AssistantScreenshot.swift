import CoreGraphics
import Foundation
import ImageIO
import ScreenCaptureKit
import UniformTypeIdentifiers

enum AssistantScreenshot {
    static let jpegQuality = 0.8

    struct Capture: Sendable {
        let jpeg: Data
        let width: Int
        let height: Int
    }

    enum Failure: Error {
        case displayNotFound
        case encodingFailed
    }

    static func capture(displayID: UInt32, displayFrame: CGRect, area: CGRect, scale: Double) async throws -> Capture {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let display = content.displays.first(where: { $0.displayID == displayID }) else {
            throw Failure.displayNotFound
        }
        let ownApps = content.applications.filter { $0.bundleIdentifier == Bundle.main.bundleIdentifier }
        let filter = SCContentFilter(display: display, excludingApplications: ownApps, exceptingWindows: [])
        let configuration = SCStreamConfiguration()
        configuration.sourceRect = area.offsetBy(dx: -displayFrame.minX, dy: -displayFrame.minY)
        configuration.width = max(1, Int((area.width * scale).rounded()))
        configuration.height = max(1, Int((area.height * scale).rounded()))
        configuration.showsCursor = true
        let image = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration)
        return Capture(jpeg: try jpeg(image), width: image.width, height: image.height)
    }

    private static func jpeg(_ image: CGImage) throws -> Data {
        let data = NSMutableData()
        guard
            let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw Failure.encodingFailed }
        CGImageDestinationAddImage(
            destination, image, [kCGImageDestinationLossyCompressionQuality: jpegQuality] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw Failure.encodingFailed }
        return data as Data
    }
}
