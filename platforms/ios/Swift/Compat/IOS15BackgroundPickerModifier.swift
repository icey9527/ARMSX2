import SwiftUI

// PHPickerViewController on every OS version (see IOS15CoverPhotoPicker
// for why the SwiftUI PhotosPicker path cannot be linked on iOS 15).
struct IOS15BackgroundPickerModifier: ViewModifier {

    @Binding var isPresented: Bool
    let onFile: (URL?) -> Void

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) {
            IOS15BackgroundMediaPicker { url in
                isPresented = false
                onFile(url)
            }
        }
    }
}
