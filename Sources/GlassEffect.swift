import SwiftUI

struct GlassEffect: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial)
    }
}

extension View {
    func glassEffect() -> some View {
        self.modifier(GlassEffect())
    }
}
