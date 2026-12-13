import SwiftUI

struct IOS15OrbitLayout<Content: View>: View {
    let horizontal: Bool
    let spacing: CGFloat
    let content: () -> Content

    init(
        horizontal: Bool,
        spacing: CGFloat,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.horizontal = horizontal
        self.spacing = spacing
        self.content = content
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            let layout = horizontal
                ? AnyLayout(HStackLayout(alignment: .center, spacing: spacing))
                : AnyLayout(ZStackLayout())

            layout {
                content()
            }
        } else {
            if horizontal {
                HStack(alignment: .center, spacing: spacing) {
                    content()
                }
            } else {
                ZStack {
                    content()
                }
            }
        }
    }
}