import Core
import SwiftUI

struct CompactList: View {
    let items: [ArchiveItem]
    let onItemSelected: (ArchiveItem) -> Void

    // NOTE: two columns on iPhone, as many as fit on iPad
    let columns = [
        GridItem(.adaptive(minimum: 140))
    ]

    var body: some View {
        LazyVGrid(columns: columns) {
            ForEach(items) { item in
                Button {
                    onItemSelected(item)
                } label: {
                    CompactItem(item: item)
                }
                .foregroundColor(.primary)
            }
        }
    }
}
