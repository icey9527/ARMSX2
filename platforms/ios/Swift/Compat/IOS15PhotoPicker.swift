import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

// MARK: - iOS 15 Photo Picker

struct IOS15PhotoPicker: UIViewControllerRepresentable {

    let onResult: (Data?) -> Void

    func makeUIViewController(
        context: Context
    ) -> PHPickerViewController {

        var configuration = PHPickerConfiguration(
            photoLibrary: .shared()
        )

        configuration.filter = .images
        configuration.selectionLimit = 1

        let picker = PHPickerViewController(
            configuration: configuration
        )

        picker.delegate = context.coordinator

        return picker
    }

    func updateUIViewController(
        _ controller: PHPickerViewController,
        context: Context
    ) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onResult: onResult)
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {

        let onResult: (Data?) -> Void

        init(onResult: @escaping (Data?) -> Void) {
            self.onResult = onResult
        }

        func picker(
            _ picker: PHPickerViewController,
            didFinishPicking results: [PHPickerResult]
        ) {

            picker.dismiss(animated: true)

            guard let provider = results.first?.itemProvider else {
                DispatchQueue.main.async {
                    self.onResult(nil)
                }
                return
            }

            guard provider.hasItemConformingToTypeIdentifier(
                UTType.image.identifier
            ) else {
                DispatchQueue.main.async {
                    self.onResult(nil)
                }
                return
            }

            provider.loadDataRepresentation(
                forTypeIdentifier: UTType.image.identifier
            ) { data, error in

                if let error {
                    NSLog(
                        "[ARMSX2 iOS15] Photo import failed: %@",
                        error.localizedDescription
                    )
                }

                DispatchQueue.main.async {
                    self.onResult(data)
                }
            }
        }
    }
}