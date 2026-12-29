import XCTest
import SwiftUI
@testable import Daybound

/// Not a real test: renders the app icon and launch artwork from the live Milo view when asked
/// (`DAYBOUND_RENDER_DIR` set), so the shipped PNGs always come from the same drawing as the app.
@MainActor
final class AssetRenderTests: XCTestCase {
    func testRenderBrandAssets() throws {
        guard let dir = ProcessInfo.processInfo.environment["DAYBOUND_RENDER_DIR"] ?? UserDefaults.standard.string(forKey: "renderDir") else {
            throw XCTSkip("Set DAYBOUND_RENDER_DIR to render brand assets")
        }
        func render<V: View>(_ view: V, size: CGFloat, name: String, scale: CGFloat = 1, opaque: Bool = true) throws {
            let renderer = ImageRenderer(content: view.frame(width: size, height: size))
            renderer.scale = scale
            renderer.isOpaque = opaque
            let data = try XCTUnwrap(renderer.uiImage?.pngData())
            try data.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name))
        }
        let icon = ZStack {
            LinearGradient(colors: [Color(hex: 0xBFE3FF), Color(hex: 0xEAF5FF)], startPoint: .top, endPoint: .bottom)
            Circle().fill(.white.opacity(0.75)).frame(width: 780, height: 780).offset(y: 60)
            MiloView(mood: .calm, size: 800).offset(x: 20, y: 20)
        }
        try render(icon, size: 1024, name: "icon-1024.png")
        try render(MiloView(mood: .calm, size: 300).frame(width: 340, height: 340), size: 340, name: "launch-milo@3x.png", scale: 3, opaque: false)
    }
}
