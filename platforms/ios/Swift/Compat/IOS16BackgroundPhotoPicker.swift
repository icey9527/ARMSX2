import SwiftUI
import PhotosUI


struct IOS16BackgroundPhotoPicker: ViewModifier {

    @Binding var isPresented: Bool
    let onResult: (Data?, String) -> Void

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.modifier(
                ModernBackgroundPhotoPicker(
                    isPresented: $isPresented,
                    onResult: onResult
                )
            )
        } else {
            content
        }
    }
}
@available(iOS 16.0, *)
private struct ModernBackgroundPhotoPicker: ViewModifier {

    @Binding var isPresented: Bool

    let onResult: (Data?, String) -> Void

    @State private var selectedItem: PhotosPickerItem?

    func body(content: Content) -> some View {
        content
            .photosPicker(
                isPresented: $isPresented,
                selection: $selectedItem,
                matching: .any(of: [.images, .videos])
            )
            .onChange(of: selectedItem) { item in
                guard let item else { return }

                selectedItem = nil

                Task {
                    let ext = item.supportedContentTypes.first?
                        .preferredFilenameExtension ?? "jpg"

                    let data = try? await item.loadTransferable(
                        type: Data.self
                    )

                    await MainActor.run {
                        onResult(data, ext)
                    }
                }
            }
    }
}