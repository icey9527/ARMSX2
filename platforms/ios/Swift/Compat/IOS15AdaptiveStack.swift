import SwiftUI

struct IOS15AdaptiveStack<Content: View>: View {
    let vertical: Bool
    let content: () -> Content

    init(
        vertical: Bool,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.vertical = vertical
        self.content = content
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            let layout = vertical
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(spacing: 10))

            layout {
                content()
            }
        } else {
            if vertical {
                VStack(alignment: .leading, spacing: 4) {
                    content()
                }
            } else {
                HStack(spacing: 10) {
                    content()
                }
            }
        }
    }
}