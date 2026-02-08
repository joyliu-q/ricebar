//
//  CommonComponents.swift
//  ricebar
//

import SwiftUI

// MARK: - Hoverable Modifier

struct HoverableModifier: ViewModifier {
    @State private var isHovered = false
    var scaleAmount: CGFloat = 1.1
    var animated: Bool = false
    
    func body(content: Content) -> some View {
        content
            .drawingGroup()
            .hoverShimmer(isHovered: isHovered)
            .scaleEffect(isHovered ? scaleAmount : 1.0)
            .onHover { hovering in
                if animated {
                    withAnimation(.easeInOut(duration: 0.2)) { isHovered = hovering }
                } else {
                    isHovered = hovering
                }
            }
    }
}

extension View {
    func hoverable(scale: CGFloat = 1.1, animated: Bool = false) -> some View {
        modifier(HoverableModifier(scaleAmount: scale, animated: animated))
    }
}

// MARK: - Icon View

struct IconView: View {
    let systemName: String
    var size: CGFloat = 20
    var color: Color = .white
    
    var body: some View {
        Image(systemName: systemName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundColor(color)
    }
}

// MARK: - Glass Card Modifier

struct GlassCardModifier: ViewModifier {
    var cornerRadius: CGFloat = 20
    
    func body(content: Content) -> some View {
        content.background(
            RoundedRectangle(cornerRadius: cornerRadius)
                .fill(Color.black.opacity(0.7))
                .background(RoundedRectangle(cornerRadius: cornerRadius).fill(.ultraThinMaterial))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.2), Color.white.opacity(0.05)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
        )
    }
}

extension View {
    func glassCard(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassCardModifier(cornerRadius: cornerRadius))
    }
}
