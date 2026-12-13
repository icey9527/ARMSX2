import SwiftUI

// MARK: - iOS 15 Path Navigation

struct IOS15PathNavigation<Route: Hashable, Root: View, Detail: View>: View {

    @Binding private var path: [Route]

    private let root: () -> Root
    private let detail: (Route) -> Detail

    init(
        path: Binding<[Route]>,
        @ViewBuilder root: @escaping () -> Root,
        @ViewBuilder detail: @escaping (Route) -> Detail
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
                    .navigationDestination(for: Route.self) { route in
                        detail(route)
                    }
            }

        } else {

            NavigationView {
                IOS15PathNavigationLevel(
                    path: $path,
                    level: 0,
                    root: root,
                    detail: detail
                )
            }
            .navigationViewStyle(.stack)
        }
    }
}

// MARK: - iOS 15 Navigation Levels

private struct IOS15PathNavigationLevel<Route: Hashable, Root: View, Detail: View>: View {

    @Binding var path: [Route]

    let level: Int
    let root: () -> Root
    let detail: (Route) -> Detail

    private var nextLevelActive: Binding<Bool> {

        Binding(
            get: {
                path.count > level
            },
            set: { active in

                guard !active else {
                    return
                }

                guard path.count > level else {
                    return
                }

                path.removeSubrange(level...)
            }
        )
    }

    var body: some View {

        ZStack {

            if level == 0 {
                root()
            } else if path.indices.contains(level - 1) {
                detail(path[level - 1])
            }

            NavigationLink(
                destination: IOS15PathNavigationLevel(
                    path: $path,
                    level: level + 1,
                    root: root,
                    detail: detail
                ),
                isActive: nextLevelActive
            ) {
                EmptyView()
            }
            .hidden()
        }
    }
}