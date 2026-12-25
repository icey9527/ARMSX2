import SwiftUI

// Navigation compatibility for iOS 15.2+
//
// iOS 15 has no NavigationStack. The recursive hidden-NavigationLink shim
// eagerly constructed the whole chain plus the destination Form on push,
// dropping frames. Rendering only the current level fixed the cost but
// lost the slide animation.
//
// This is a small state machine instead (reviewed design):
// - One driver entry point; path changes are only observed, never used
//   to drive animation directly.
// - At most two layers mounted (outgoing + incoming), each with stable
//   identity, opaque background and its own header, so content never
//   leaks through during the slide.
// - Prepare/animate two phases: the incoming layer is inserted at its
//   start offset without animation; its onAppear starts the animation,
//   so first-frame Form construction is not inside the animation.
// - Input routes to the incoming layer only; outgoing is disabled,
//   hit-test transparent and accessibility hidden, then unmounted.
// - Rapid navigation settles the running transition first.

struct IOS15SettingsNavigation<Root: View, Detail: View>: View {

    @Binding var path: [SettingsPane]

    let root: () -> Root
    let detail: (SettingsPane) -> Detail

    init(
        path: Binding<[SettingsPane]>,
        @ViewBuilder root: @escaping () -> Root,
        @ViewBuilder detail: @escaping (SettingsPane) -> Detail
    ) {
        self._path = path
        self.root = root
        self.detail = detail
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            NavigationStack(path: $path) {
                root()
                    .navigationDestination(for: SettingsPane.self) { pane in
                        detail(pane)
                    }
            }
        } else {
            IOS15SettingsStack(path: $path, root: root, detail: detail)
        }
    }
}

private enum SettingsRoute: Equatable {
    case root
    case pane(SettingsPane)
}

private struct SettingsLayer: Identifiable {
    let id: Int
    let route: SettingsRoute
}

private struct IOS15SettingsStack<Root: View, Detail: View>: View {

    @Binding var path: [SettingsPane]
    let root: () -> Root
    let detail: (SettingsPane) -> Detail

    @State private var current: SettingsLayer
    @State private var outgoing: SettingsLayer?
    @State private var progress: CGFloat = 1
    @State private var direction: CGFloat = 1
    @State private var token = 0
    @State private var nextID = 1

    init(
        path: Binding<[SettingsPane]>,
        root: @escaping () -> Root,
        detail: @escaping (SettingsPane) -> Detail
    ) {
        self._path = path
        self.root = root
        self.detail = detail
        let route: SettingsRoute = path.wrappedValue.last.map(SettingsRoute.pane) ?? .root
        self._current = State(initialValue: SettingsLayer(id: 0, route: route))
    }

    var body: some View {
        NavigationView {
            GeometryReader { geo in
                ZStack {
                    ForEach(layers) { layer in
                        layerView(layer, width: geo.size.width)
                    }
                }
                .clipped()
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(.stack)
        // Observe only; the driver below owns the transition.
        .onChangeCompat(of: path) { _, newPath in
            let route: SettingsRoute = newPath.last.map(SettingsRoute.pane) ?? .root
            drive(to: route)
        }
    }

    private var layers: [SettingsLayer] {
        if let outgoing {
            return [outgoing, current]
        }
        return [current]
    }

    // Single entry point for every transition.
    private func drive(to route: SettingsRoute) {
        guard route != current.route else { return }
        // Settle any running transition before starting the next.
        outgoing = nil
        progress = 1
        token += 1

        direction = isPush(to: route) ? 1 : -1
        outgoing = current
        current = SettingsLayer(id: nextID, route: route)
        nextID += 1
        // Prepare phase: inserted at start offset, no animation.
        progress = 0
    }

    private func isPush(to route: SettingsRoute) -> Bool {
        switch (current.route, route) {
        case (.root, .pane):
            return true
        case (.pane, .root):
            return false
        case (.pane, .pane):
            // Deeper or same-depth replace: path length decides.
            return path.count >= 2
        case (.root, .root):
            return true
        }
    }

    @ViewBuilder
    private func layerView(_ layer: SettingsLayer, width: CGFloat) -> some View {
        let isCurrent = layer.id == current.id
        let offset: CGFloat = isCurrent
            ? (1 - progress) * width * direction
            : -progress * 0.25 * width * direction

        VStack(spacing: 0) {
            if case .pane(let pane) = layer.route {
                header(pane: pane)
            }
            content(layer.route)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(uiColor: .systemGroupedBackground))
        .offset(x: offset)
        .shadow(color: .black.opacity(isCurrent && outgoing != nil ? 0.18 : 0), radius: 12, x: -4)
        .disabled(!isCurrent)
        .allowsHitTesting(isCurrent)
        .accessibilityHidden(!isCurrent)
        .onAppear {
            if isCurrent {
                animateIn()
            }
        }
    }

    @ViewBuilder
    private func content(_ route: SettingsRoute) -> some View {
        switch route {
        case .root:
            root()
        case .pane(let pane):
            detail(pane)
        }
    }

    private func header(pane: SettingsPane) -> some View {
        HStack(spacing: 4) {
            Button {
                if !path.isEmpty {
                    path.removeLast()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.body.weight(.semibold))
                    Text(SettingsStore.shared.localized("Back"))
                }
            }
            Spacer()
            Text(SettingsStore.shared.localized(pane.title))
                .font(.headline)
            Spacer()
            // Balance the back button so the title stays centred.
            Color.clear.frame(width: 60, height: 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(uiColor: .systemGroupedBackground))
    }

    // Animate phase, triggered by the incoming layer's onAppear so the
    // first-frame construction happens before the animation starts.
    private func animateIn() {
        guard outgoing != nil, progress == 0 else { return }
        let myToken = token
        DispatchQueue.main.async {
            guard myToken == token, outgoing != nil else { return }
            withAnimation(.easeInOut(duration: 0.28)) {
                progress = 1
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
                guard myToken == token else { return }
                outgoing = nil
            }
        }
    }
}
