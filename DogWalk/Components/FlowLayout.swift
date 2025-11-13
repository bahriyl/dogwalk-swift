// Components/FlowLayout.swift
import SwiftUI

struct FlowLayout<Data: RandomAccessCollection, Content: View>: View where Data.Element: Hashable {
    let data: Data
    let content: (Data.Element) -> Content
    let spacing: CGFloat

    init(_ data: Data, spacing: CGFloat = 10, @ViewBuilder content: @escaping (Data.Element) -> Content) {
        self.data = data
        self.content = content
        self.spacing = spacing
    }

    var body: some View {
        var width: CGFloat = 0
        var height: CGFloat = 0

        return GeometryReader { geo in
            ZStack(alignment: .topLeading) {
                ForEach(Array(data), id: \.self) { item in
                    content(item)
                        .padding(.bottom, spacing)
                        .alignmentGuide(.leading) { d in
                            if abs(width - d.width) > geo.size.width {
                                width = 0
                                height -= d.height + spacing
                            }
                            let result = width
                            width -= d.width + spacing
                            return result
                        }
                        .alignmentGuide(.top) { _ in
                            let result = height
                            // reset accumulators at the end of layout pass
                            if isLast(item, in: data) {
                                width = 0
                                height = 0
                            }
                            return result
                        }
                }
            }
        }
        .frame(height: intrinsicHeight(in: UIScreen.main.bounds.width - 32)) // crude but ok for previews
    }

    private func isLast(_ element: Data.Element, in collection: Data) -> Bool {
        // Safely determine if the element is the last by comparing indices
        guard let lastIndex = collection.indices.last,
              let idx = collection.firstIndex(of: element) else { return false }
        return idx == lastIndex
    }

    private func intrinsicHeight(in totalWidth: CGFloat) -> CGFloat {
        var currentWidth: CGFloat = 0
        var height: CGFloat = 0
        for _ in data {
            // fallback fixed line height for pills
            let w: CGFloat = 110
            let h: CGFloat = 42
            if currentWidth + w > totalWidth { currentWidth = 0; height += h + spacing }
            currentWidth += w + spacing
        }
        return height + 42
    }
}
