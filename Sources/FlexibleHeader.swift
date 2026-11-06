import SwiftUI

struct FlexibleHeaderContent: ViewModifier {
    func body(content: Content) -> some View {
        GeometryReader { geo in
            let minY = geo.frame(in: .global).minY
            let isScrollingDown = minY > 0
            
            content
                .frame(width: geo.size.width, height: geo.size.height + (isScrollingDown ? minY : 0))
                .offset(y: isScrollingDown ? -minY : 0)
        }
    }
}

struct FlexibleHeaderScrollView: ViewModifier {
    func body(content: Content) -> some View {
        content
            .coordinateSpace(name: "scroll")
    }
}

extension View {
    func flexibleHeaderContent() -> some View {
        self.modifier(FlexibleHeaderContent())
    }
    
    func flexibleHeaderScrollView() -> some View {
        self.modifier(FlexibleHeaderScrollView())
    }
}
