import SwiftUI

extension Double {
    /// Single column content: cards, forms, text
    static let readableWidth = 640.0
    /// Content that splits into columns: grids of keys, categories
    static let gridWidth = 960.0
}

extension View {
    /// Centers the content and keeps it from stretching across an iPad window.
    /// Any iPhone screen is narrower than the limit, so it's a no-op there.
    func readableWidth(_ maxWidth: Double = .readableWidth) -> some View {
        self
            .frame(maxWidth: maxWidth)
            .frame(maxWidth: .infinity)
    }

    /// Reports the actual width of the view. Use it instead of the screen
    /// width, an iPad window can be smaller than the screen.
    func onWidthChange(
        perform action: @escaping (Double) -> Void
    ) -> some View {
        background {
            GeometryReader { proxy in
                Color.clear
                    .onAppear {
                        action(proxy.size.width)
                    }
                    .onChange(of: proxy.size.width) { width in
                        action(width)
                    }
            }
        }
    }
}
