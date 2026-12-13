import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

struct IOS15BackgroundMediaPicker: UIViewControllerRepresentable {

    let onResult: (URL?) -> Void

    func makeUIViewController(
        context: Context
    ) -> PHPickerViewController {

        var configuration = PHPickerConfiguration(
            photoLibrary: .shared()
        )

        configuration.filter = .any(of: [.images, .videos])
        configuration.selectionLimit = 1
        configuration.preferredAssetRepresentationMode = .current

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

        let onResult: (URL?) -> Void

        init(onResult: @escaping (URL?) -> Void) {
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

            let typeIdentifier: String

            if let movieType = provider.registeredTypeIdentifiers.first(
                where: { UTType($0)?.conforms(to: .movie) == true }
            ) {
                typeIdentifier = movieType
            } else if let imageType = provider.registeredTypeIdentifiers.first(
                where: { UTType($0)?.conforms(to: .image) == true }
            ) {
                typeIdentifier = imageType
            } else {
                DispatchQueue.main.async {
                    self.onResult(nil)
                }
                return
            }

            provider.loadFileRepresentation(
                forTypeIdentifier: typeIdentifier
            ) { [weak self] sourceURL, error in

                guard let self else { return }

                guard let sourceURL else {
                    if let error {
                        NSLog(
                            "[ARMSX2 iOS15] Media picker error: %@",
                            error.localizedDescription
                        )
                    }

                    DispatchQueue.main.async {
                        self.onResult(nil)
                    }
                    return
                }

                do {
                    let ext = sourceURL.pathExtension.isEmpty
                        ? (UTType(typeIdentifier)?.preferredFilenameExtension ?? "dat")
                        : sourceURL.pathExtension

                    let destination = FileManager.default.temporaryDirectory
                        .appendingPathComponent(
                            "armsx2-ios15-background-" + UUID().uuidString
                        )
                        .appendingPathExtension(ext)

                    try FileManager.default.copyItem(
                        at: sourceURL,
                        to: destination
                    )

                    DispatchQueue.main.async {
                        self.onResult(destination)
                    }

                } catch {
                    NSLog(
                        "[ARMSX2 iOS15] Media copy failed: %@",
                        error.localizedDescription
                    )

                    DispatchQueue.main.async {
                        self.onResult(nil)
                    }
                }
            }
        }
    }
}