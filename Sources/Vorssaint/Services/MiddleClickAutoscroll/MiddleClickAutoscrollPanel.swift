// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import AppKit
import SwiftUI

/// The mark left where autoscroll started. It takes no clicks and never
/// becomes key, so the app underneath keeps everything it had.
final class MiddleClickAutoscrollPanel {
    private static let size: CGFloat = 32
    private var panel: NSPanel?
    private let model = MiddleClickAutoscrollAnchorModel()

    /// `point` is in the window server's coordinates, origin top-left.
    func show(at point: CGPoint) {
        guard let primary = NSScreen.screens.first else { return }
        model.directions = []
        let panel = panel ?? makePanel()
        self.panel = panel
        panel.setFrameOrigin(NSPoint(x: (point.x - Self.size / 2).rounded(),
                                     y: (primary.frame.maxY - point.y - Self.size / 2).rounded()))
        panel.orderFrontRegardless()
    }

    /// Lights the arrows for the way the content moves. Called every frame, so
    /// only a change redraws.
    func point(_ directions: MiddleClickAutoscrollSupport.Directions) {
        guard model.directions != directions else { return }
        model.directions = directions
    }

    func hide() {
        panel?.orderOut(nil)
        panel = nil
    }

    private func makePanel() -> NSPanel {
        let panel = OverlayPanel(contentRect: NSRect(x: 0, y: 0, width: Self.size, height: Self.size),
                                 styleMask: [.borderless, .nonactivatingPanel],
                                 backing: .buffered, defer: false)
        panel.level = .screenSaver
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.collectionBehavior = [
            .canJoinAllSpaces, .fullScreenAuxiliary, .canJoinAllApplications,
            .transient, .ignoresCycle,
        ]
        panel.contentView = NSHostingView(rootView: MiddleClickAutoscrollAnchor(model: model, size: Self.size))
        return panel
    }
}

private final class MiddleClickAutoscrollAnchorModel: ObservableObject {
    @Published var directions: MiddleClickAutoscrollSupport.Directions = []
}

/// A dot with an arrow on each side. At rest all four are alike; while
/// scrolling only the ones the content follows stay lit.
private struct MiddleClickAutoscrollAnchor: View {
    @ObservedObject var model: MiddleClickAutoscrollAnchorModel
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(.primary)
                .frame(width: size * 0.12, height: size * 0.12)
            arrow("arrowtriangle.up.fill", .up, x: 0, y: -1)
            arrow("arrowtriangle.down.fill", .down, x: 0, y: 1)
            arrow("arrowtriangle.left.fill", .left, x: -1, y: 0)
            arrow("arrowtriangle.right.fill", .right, x: 1, y: 0)
        }
        .frame(width: size - 2, height: size - 2)
        .background(.regularMaterial, in: Circle())
        .overlay(Circle().strokeBorder(Color.primary.opacity(0.35), lineWidth: 1))
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func arrow(_ symbol: String, _ direction: MiddleClickAutoscrollSupport.Directions,
                       x: CGFloat, y: CGFloat) -> some View {
        let lit = model.directions.contains(direction)
        return Image(systemName: symbol)
            .font(.system(size: size * 0.24, weight: .bold))
            .foregroundStyle(lit ? Color.accentColor : Color.primary)
            .opacity(lit ? 1 : (model.directions.isEmpty ? 0.7 : 0.2))
            .offset(x: x * size * 0.29, y: y * size * 0.29)
    }
}
