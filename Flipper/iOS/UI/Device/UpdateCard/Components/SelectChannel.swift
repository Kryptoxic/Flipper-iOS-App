import Core

import SwiftUI

struct SelectChannel: View {
    let version: Update.Version
    let onChannelSelected: (Update.Channel) -> Void

    @State private var showChannelSelector = false
    @State private var buttonFrame: CGRect = .zero

    // NOTE: aligns the popup with the edge of the card
    private var cardPadding: Double { 12 }

    var body: some View {
        SelectChannelButton(version: version) {
            showChannelSelector = true
        }
        .background(GeometryReader {
            Color.clear.preference(
                key: FrameKey.self,
                value: $0.frame(in: .global))
        })
        .onPreferenceChange(FrameKey.self) {
            buttonFrame = $0
        }
        .popup(isPresented: $showChannelSelector) {
            GeometryReader { proxy in
                let origin = proxy.frame(in: .global).origin
                let trailing = buttonFrame.maxX + cardPadding

                SelectChannelPopup {
                    showChannelSelector = false
                    onChannelSelected($0)
                }
                .offset(
                    x: trailing - SelectChannelPopup.width - origin.x,
                    y: buttonFrame.maxY - origin.y
                )
            }
        }
    }
}

private struct FrameKey: PreferenceKey {
    static let defaultValue: CGRect = .zero

    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}

struct SelectChannelButton: View {
    let version: Update.Version
    var action: () -> Void

    public var text: String {
        switch version.channel {
        case .development: return "Dev \(version.name)"
        case .candidate: return "RC \(version.name.dropLast(3))"
        case .release: return "Release \(version.name)"
        case .custom: return "Custom"
        }
    }

    var body: some View {
        Button {
            action()
        } label: {
            HStack(spacing: 6) {
                Spacer()

                Text(text)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(version.color)

                Image(systemName: "chevron.down")
                    .foregroundColor(.black30)
            }
            .frame(height: 44)
        }
    }
}
