import SwiftUI

struct IOS15MultilineTextField: View {

    let placeholder: String
    @Binding var text: String
    let minLines: Int
    let maxLines: Int

    init(
        _ placeholder: String,
        text: Binding<String>,
        minLines: Int = 1,
        maxLines: Int = 3
    ) {
        self.placeholder = placeholder
        self._text = text
        self.minLines = minLines
        self.maxLines = maxLines
    }

    @ViewBuilder
    var body: some View {
        if #available(iOS 16.0, *) {
            TextField(
                placeholder,
                text: $text,
                axis: .vertical
            )
            .lineLimit(minLines...maxLines)
        } else {
            ZStack(alignment: .topLeading) {

                if text.isEmpty {
                    Text(placeholder)
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 8)
                        .allowsHitTesting(false)
                }

                TextEditor(text: $text)
                    .frame(
                        minHeight: CGFloat(minLines) * 22,
                        maxHeight: CGFloat(maxLines) * 22
                    )
                    .opacity(text.isEmpty ? 0.85 : 1)
            }
        }
    }
}