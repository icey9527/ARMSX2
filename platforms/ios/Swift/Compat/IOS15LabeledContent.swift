import SwiftUI

// LabeledContent compatibility for iOS 15.2+

struct IOS15LabeledContent<LabelView: View, Content: View>: View {

    private let labelView: LabelView
    private let contentView: Content

    init(
        @ViewBuilder content: () -> Content,
        @ViewBuilder label: () -> LabelView
    ) {
        self.labelView = label()
        self.contentView = content()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            labelView
                .foregroundColor(.secondary)

            Spacer(minLength: 8)

            contentView
                .multilineTextAlignment(.trailing)
        }
        .frame(maxWidth: .infinity)
    }
}

extension IOS15LabeledContent where LabelView == Text {

    init(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            content: content,
            label: { Text(title) }
        )
    }

    init(
        _ title: LocalizedStringKey,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            content: content,
            label: { Text(title) }
        )
    }
}

extension IOS15LabeledContent
where LabelView == Text, Content == Text {

    init(_ title: String, value: String) {
        self.init(
            content: { Text(value) },
            label: { Text(title) }
        )
    }

    init(_ title: LocalizedStringKey, value: String) {
        self.init(
            content: { Text(value) },
            label: { Text(title) }
        )
    }
}