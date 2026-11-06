import SwiftUI

struct FluidButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1.0)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.7, blendDuration: 0.1), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == FluidButtonStyle {
    static var fluid: FluidButtonStyle {
        FluidButtonStyle()
    }
}
