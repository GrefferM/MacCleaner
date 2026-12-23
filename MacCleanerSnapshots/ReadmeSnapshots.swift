import AppKit
import Core
@testable import MacCleaner
import SwiftUI
import Testing

@Suite(.serialized)
struct ReadmeSnapshots {
    private static let themes = [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)]
    private static let sidebar = CGSize(width: 220, height: 728)
    private static let sheet = CGSize(width: 720, height: 403)
    private static let icons = CGRect(x: 76, y: 203.5, width: 16, height: 22)
    private static let desktop = CGSize(width: 460, height: 460)

    @Test func overview() async throws {
        try await window("readme-overview", screen: .overview)
    }

    @Test func disk() async throws {
        try await window("readme-disk", screen: .disk, focus: ReadmeSample.focus)
    }

    @Test func cleanup() async throws {
        let findings = ReadmeSample.cleanup

        for (theme, appearance) in Self.themes {
            let session = CleanupSession(
                findings: findings,
                running: [:],
                cleaner: StubCleaning(sample: CleanupSample.plan(findings))
            )

            let sheet = try await image(
                CleanupSheet(session: session, onClose: {}),
                size: Self.sheet,
                isWindowed: false,
                appearance: appearance
            )

            try save(ReadmeFrame { sheet }, name: "readme-cleanup-\(theme)")
        }
    }

    @Test func monitor() async throws {
        let load = try await LoadSample.store()

        let card = MonitorCard(load: load)
            .background(.white.opacity(0.16), in: .rect(cornerRadius: 28))
            .overlay {
                RoundedRectangle(cornerRadius: 28)
                    .strokeBorder(.white.opacity(0.22), lineWidth: 1)
            }
            .frame(width: Self.desktop.width, height: Self.desktop.height)
            .background {
                LinearGradient(
                    colors: [Color(red: 0.10, green: 0.28, blue: 0.38), Color(red: 0.44, green: 0.27, blue: 0.42)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
            .environment(\.colorScheme, .dark)

        let desktop = try await image(card, size: Self.desktop, isWindowed: false, appearance: .darkAqua)

        let frame = desktop
            .overlay(alignment: .topLeading) { grayIcons }
            .clipShape(.rect(cornerRadius: 24))

        try save(frame, name: "readme-monitor")
    }

    private var grayIcons: some View {
        VStack(spacing: Self.icons.height - Self.icons.width) {
            ForEach(0..<8, id: \.self) { _ in
                Rectangle()
                    .fill(.gray)
                    .frame(width: Self.icons.width, height: Self.icons.width)
            }
        }
        .offset(x: Self.icons.minX, y: Self.icons.minY)
        .blendMode(.saturation)
    }

    private func window(_ name: String, screen: Screen, focus: Finding.ID? = nil) async throws {
        let fixture = try await ReadmeFixture()

        _ = try await image(fixture.shell(screen, focus: focus), size: Snapshot.defaultSize, appearance: .aqua)

        for (theme, appearance) in Self.themes {
            let shell = try await image(
                fixture.shell(screen, focus: focus),
                size: Snapshot.defaultSize,
                appearance: appearance
            )

            let sidebar = try await image(
                fixture.sidebar(screen),
                size: Self.sidebar,
                isWindowed: false,
                appearance: appearance
            )

            let frame = ReadmeFrame {
                shell
                    .background(alignment: .bottomLeading) { sidebar }
                    .background(alignment: .leading) {
                        Rectangle()
                            .fill(.bgSidebar)
                            .frame(width: Self.sidebar.width)
                    }
            }

            try save(frame.environment(\.colorScheme, theme == "dark" ? .dark : .light), name: "\(name)-\(theme)")
        }
    }

    private func image(
        _ content: some View,
        size: CGSize,
        isWindowed: Bool = true,
        appearance: NSAppearance.Name
    ) async throws -> some View {
        let png = try await Snapshot.render(
            content,
            size: size,
            isWindowed: isWindowed,
            settle: .seconds(4),
            appearance: appearance
        )

        return Image(nsImage: try #require(NSImage(data: png)))
            .resizable()
            .frame(width: size.width, height: size.height)
    }

    private func save(_ view: some View, name: String) throws {
        let renderer = ImageRenderer(content: view)

        renderer.scale = 2

        let image = try #require(renderer.cgImage)
        let png = try #require(NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]))

        try Snapshot.write(png, name: name)
    }
}
