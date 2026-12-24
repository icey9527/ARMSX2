import SwiftUI

// Always use PHPickerViewController (iOS 14+). The SwiftUI PhotosPicker /
// loadTransferable path pulls in CoreTransferable and _PhotosUI_SwiftUI
// (iOS 16+ only); even behind #available and weak-linked, the Data:
// Transferable conformance descriptor made dyld abort at launch on iOS 15.6
// ("Library not loaded: CoreTransferable.framework"). Do not reintroduce
// PhotosPickerItem/loadTransferable on this branch.
struct IOS15CoverPhotoPicker: ViewModifier {

    @Binding var isPresented: Bool
    let onData: (Data?) -> Void

    func body(content: Content) -> some View {
        content.sheet(isPresented: $isPresented) {
            IOS15PhotoPicker { data in
                isPresented = false
                onData(data)
            }
        }
    }
}
