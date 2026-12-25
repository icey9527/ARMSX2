import SwiftUI

// Navigation compatibility for iOS 15.2+
//
// iOS 15 has no NavigationStack. The previous shim emulated it with a
// recursive chain of hidden NavigationLinks (level -> level + 1). iOS 15
// eagerly evaluates a NavigationLink's destination, so pushing one
// settings page constructed the whole chain plus the destination Form
// up front, which dropped frames on every settings transition (the same
// eager-evaluation behaviour that made ARMSX3's wizard recurse).
//
// Instead, iOS 15 renders only the current level -- the root list, or
// path.last -- and provides a custom back button that truncates the
// path. No hidden links, no eager destination construction.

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
            NavigationView {
                currentLevel
            }
            .navigationViewStyle(.stack)
        }
    }

    @ViewBuilder
    private var currentLevel: some View {
        if let pane = path.last {
            detail(pane)
                .navigationBarBackButtonHidden(true)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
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
                    }
                }
        } else {
            root()
        }
    }
}
