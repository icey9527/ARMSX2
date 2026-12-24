import SwiftUI

// No-op: background photo picking is handled on every OS version by
// IOS15BackgroundPickerModifier (PHPickerViewController). The former
// SwiftUI PhotosPicker/loadTransferable implementation referenced
// CoreTransferable/_PhotosUI_SwiftUI (iOS 16+ only) and made dyld abort
// at launch on iOS 15.6 despite #available guards and weak linking.
// Kept as a stub so existing call sites stay unchanged.
struct IOS16BackgroundPhotoPicker: ViewModifier {

    @Binding var isPresented: Bool
    let onResult: (Data?, String) -> Void

    func body(content: Content) -> some View {
        content
    }
}
