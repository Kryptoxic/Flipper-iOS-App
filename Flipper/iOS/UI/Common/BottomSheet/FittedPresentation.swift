import SwiftUI

extension View {
    // NOTE: iPad centers the sheet and ignores detents,
    // so without fitting a small content gets a full size sheet
    @ViewBuilder
    func padPresentationFitted() -> some View {
        if #available(iOS 18.0, *), onPad {
            self.presentationSizing(.fitted)
        } else {
            self
        }
    }
}
