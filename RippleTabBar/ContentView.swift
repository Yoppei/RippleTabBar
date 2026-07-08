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

    var body: some View {
        ZStack {
            tabItems
            rippleEffects
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .coordinateSpace(name: CoordinateSpaceName.container)
    }

    private var tabItems: some View {
        HStack {
            ForEach(TabItem.allCases) { tabItem in
                TabItemView(
                    tabItem: tabItem,
                    isSelected: selectedTab == tabItem,
                    onTappedAt: { location in
                        select(tabItem, at: location)
                    }
                )
            }
        }
        .animation(.default, value: selectedTab)
    }

    private var rippleEffects: some View {
        ForEach(ripples) { ripple in
            RippleView(ripple: ripple)
        }
    }

    private func select(_ tabItem: TabItem, at location: CGPoint) {
        guard selectedTab != tabItem else { return }

        addRipple(at: location)
        selectedTab = tabItem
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

    let tabItem: TabItem
    let isSelected: Bool
    let onTappedAt: (CGPoint) -> Void

    var body: some View {
        HStack {
            Image(systemName: tabItem.systemImageName)
            if isSelected {
                Text(tabItem.label)
                    .transition(.blurReplace)
            }
        }
        .frame(maxWidth: isSelected ? .infinity : nil)
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.indigo.opacity(isSelected ? 1.0 : 0.4), in: .capsule)
        .contentShape(.capsule)
        .clipShape(.capsule)
        .onTapGesture(coordinateSpace: .named(CoordinateSpaceName.container)) { location in
            onTappedAt(location)
        }
    }
}

private enum TabItem: CaseIterable, Identifiable {
    case home
    case search
    case favorites
    case settings

    var id: Self { self }

    var systemImageName: String {
        switch self {
        case .home:
            "house"
        case .search:
            "magnifyingglass"
        case .favorites:
            "star"
        case .settings:
            "gearshape"
        }
    }

    var label: String {
        switch self {
        case .home:
            "Home"
        case .search:
            "Search"
        case .favorites:
            "Favorites"
        case .settings:
            "Settings"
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

    var body: some View {
        Circle()
            .strokeBorder(lineWidth: lineWidth)
            .frame(width: rippleWidth, height: rippleWidth)
            .frame(maxWidth: Constants.maxWidth)
            .clipShape(.circle)
            .opacity(opacity)
            .position(ripple.location)
            .animation(.smooth(duration: Constants.duration), value: ripple.progress)
    }

    private var rippleWidth: CGFloat {
        ripple.progress * Constants.maxWidth
    }

    private var lineWidth: CGFloat {
        initialStrokeLineWidth * CGFloat(1 - ripple.progress)
    }

    private var opacity: Double {
        initialRippleOpacity * (1 - ripple.progress)
    }

    private var initialStrokeLineWidth: CGFloat {
        Constants.maxWidth / 2
    }

    private var initialRippleOpacity: Double {
        Constants.maxOpacity / 2
    }

    private enum Constants {
        static let maxWidth: CGFloat = 100
        static let maxOpacity: Double = 1.0
        static let duration: TimeInterval = 0.8
    }
}

private enum CoordinateSpaceName {
    static let container = "container"
}

#Preview {
    ContentView()
}
