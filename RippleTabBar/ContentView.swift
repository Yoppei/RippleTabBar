//
//  ContentView.swift
//  RippleTabBar
//
//  Created by Yohei Okawa on 2026/06/03.
//

import SwiftUI

struct ContentView: View {

    var body: some View {
        RippleTabView()
            .padding(.horizontal)
    }
}

private struct RippleTabView: View {

    @State private var selectedTab: TabItem = .home
    @State private var ripples: [Ripple] = []

    private enum TabItem: CaseIterable, Identifiable {
        case home
        case search
        case favorites
        case settings

        var id: Self { return self }

        var systemImageName: String {
            switch self {
            case .home:
                return "house"
            case .search:
                return "magnifyingglass"
            case .favorites:
                return "star"
            case .settings:
                return "gearshape"
            }
        }

        var label: String {
            switch self {
            case .home:
                return "Home"
            case .search:
                return "Search"
            case .favorites:
                return "Favorites"
            case .settings:
                return "Settings"
            }
        }
    }

    var body: some View {
        ZStack {
            HStack {
                ForEach(TabItem.allCases) { tabItem in
                    TabItemView(systemImageName: tabItem.systemImageName, label: tabItem.label, selected: selectedTab == tabItem) { location in
                        guard selectedTab != tabItem else { return }
                        addRipple(at: location)
                        selectedTab = tabItem
                    }
                }
            }
            .animation(.default, value: selectedTab)
            ForEach(ripples) { ripple in
                RippleView(ripple: ripple)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .coordinateSpace(name: "container")
    }

    private func addRipple(at location: CGPoint) {
        let ripple = Ripple(location: location)
        ripples.append(ripple)

        Task { @MainActor in
            updateRipple(id: ripple.id) {
                $0.finish()
            }
            try? await Task.sleep(for: Ripple.lifetime)
            removeRipple(id: ripple.id)
        }
    }

    private func updateRipple(id: Ripple.ID, update: (inout Ripple) -> Void) {
        guard let index = ripples.firstIndex(where: { $0.id == id }) else { return }
        update(&ripples[index])
    }

    private func removeRipple(id: Ripple.ID) {
        ripples.removeAll { $0.id == id }
    }
}

private struct TabItemView: View {

    let systemImageName: String
    let label: String
    let selected: Bool
    let onTappedAt: (CGPoint) -> Void

    var body: some View {
        HStack {
            Image(systemName: systemImageName)
            if selected {
                Text(label)
                    .transition(.blurReplace)
            }
        }
        .frame(maxWidth: selected ? .infinity : nil)
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.indigo.opacity(selected ? 1.0 : 0.4), in: .capsule)
        .contentShape(.capsule)
        .clipShape(.capsule)
        .onTapGesture(coordinateSpace: .named("container")) { location in
            onTappedAt(location)
        }
    }
}

private struct Ripple: Identifiable {
    let id = UUID()
    let location: CGPoint
    private(set) var progress: Double = .zero

    static let lifetime: Duration = .seconds(5)

    mutating func finish() {
        progress = 1
    }
}

private struct RippleView: View {
    let ripple: Ripple
    let maxRippleWidth: CGFloat = 100
    let maxRippleOpacity: Double = 1.0
    let duration: TimeInterval = 0.8

    var body: some View {
        Circle()
            .strokeBorder(lineWidth: lineWidth)
            .frame(width: rippleWidth, height: rippleWidth)
            .frame(maxWidth: maxRippleWidth)
            .clipShape(.circle)
            .opacity(opacity)
            .position(ripple.location)
            .animation(.smooth(duration: duration), value: ripple.progress)
    }

    private var rippleWidth: CGFloat {
        ripple.progress * maxRippleWidth
    }

    private var lineWidth: CGFloat {
        initialStrokeLineWidth * CGFloat(1 - ripple.progress)
    }

    private var opacity: Double {
        initialRippleOpacity * (1 - ripple.progress)
    }

    private var initialStrokeLineWidth: CGFloat {
        maxRippleWidth / 2
    }

    private var initialRippleOpacity: Double {
        maxRippleOpacity / 2
    }
}

#Preview {
    ContentView()
}
