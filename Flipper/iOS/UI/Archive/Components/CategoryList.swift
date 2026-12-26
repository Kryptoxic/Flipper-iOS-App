import Core
import SwiftUI

struct CategoryList: View {
    let items: [ArchiveItem]
    let onItemSelected: (ArchiveItem) -> Void

    // NOTE: single column on iPhone, as many as fit on iPad
    let columns = [
        GridItem(.adaptive(minimum: 280), spacing: 14)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 14) {
            ForEach(items) { item in
                Button {
                    onItemSelected(item)
                } label: {
                    CategoryItem(item: item)
                }
                .foregroundColor(.primary)
            }
        }
    }
}
