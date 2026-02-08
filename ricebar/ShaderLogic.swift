//
//  ShaderLogic.swift
//  ricebar
//
//  Created by Joy Liu on 11/17/24.
//

import SwiftUI

extension View {
    func colorShader() -> some View {
        modifier(ColorShader())
    }
    
    func sizeAwareColorShader() -> some View {
            modifier(SizeAwareColorShader())
    }
    func timeVaryingShader() -> some View {
        modifier(TimeVaryingShader())
    }
    func timeVaryingShaderLight() -> some View {
        modifier(TimeVaryingShaderLight())
    }
}

struct ColorShader: ViewModifier {
    func body(content: Content) -> some View {
        content
            .colorEffect(ShaderLibrary.color())
    }
}
struct SizeAwareColorShader: ViewModifier {
    func body(content: Content) -> some View {
        content.visualEffect { content, proxy in
            content
                .colorEffect(ShaderLibrary.sizeAwareColor(
                    .float2(proxy.size)
                ))
        }
    }
}

struct TimeVaryingShader: ViewModifier {
    @ObservedObject private var userSettings = UserSettings.shared
    private let startDate = Date()
    
    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1/30)) { timeline in
            content.visualEffect { content, proxy in
                content
                    .colorEffect(
                        ShaderLibrary.timeVaryingColor(
                            .float2(proxy.size),
                            .float(timeline.date.timeIntervalSince(startDate)),
                            .float4(
                                Float(userSettings.shaderBaseColor.cgColor?.components?[0] ?? 0),
                                Float(userSettings.shaderBaseColor.cgColor?.components?[1] ?? 0),
                                Float(userSettings.shaderBaseColor.cgColor?.components?[2] ?? 0),
                                Float(userSettings.shaderBaseColor.cgColor?.components?[3] ?? 1)
                            )
                        )
                    )
            }
        }
    }
}


struct TimeVaryingShaderLight: ViewModifier {
    
    private let startDate = Date()
    
    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1/30)) { _ in
            content.visualEffect { content, proxy in
                content
                    .colorEffect(
                        ShaderLibrary.timeVaryingColorLight(
                            .float2(proxy.size),
                            .float(startDate.timeIntervalSinceNow)
                        )
                    )
            }
        }
    }
}

struct HoverShimmerShader: ViewModifier {
    let isHovered: Bool
    private let startDate = Date()
    
    func body(content: Content) -> some View {
        if isHovered {
            TimelineView(.animation(minimumInterval: 1/30)) { timeline in
                content.visualEffect { content, proxy in
                    content
                        .colorEffect(
                            ShaderLibrary.hoverShimmer(
                                .float2(proxy.size),
                                .float(timeline.date.timeIntervalSince(startDate)),
                                .float(1.0)
                            )
                        )
                }
            }
        } else {
            content
        }
    }
}

extension View {
    func hoverShimmer(isHovered: Bool) -> some View {
        modifier(HoverShimmerShader(isHovered: isHovered))
    }
    
    func noiseGrain(intensity: Float = 0.02) -> some View {
        modifier(NoiseGrainShader(intensity: intensity))
    }
    
    func innerHighlight(strength: Float = 0.08) -> some View {
        modifier(InnerHighlightShader(strength: strength))
    }
    
    func macOSMaterial(tintColor: Color = .white) -> some View {
        modifier(MacOSMaterialShader(tintColor: tintColor))
    }
}

struct NoiseGrainShader: ViewModifier {
    let intensity: Float
    private let startDate = Date()
    
    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1/30)) { timeline in
            content
                .colorEffect(
                    ShaderLibrary.noiseGrain(
                        .float(timeline.date.timeIntervalSince(startDate)),
                        .float(intensity)
                    )
                )
        }
    }
}

struct InnerHighlightShader: ViewModifier {
    let strength: Float
    
    func body(content: Content) -> some View {
        content.visualEffect { content, proxy in
            content
                .colorEffect(
                    ShaderLibrary.innerHighlight(
                        .float2(proxy.size),
                        .float(strength)
                    )
                )
        }
    }
}

struct MacOSMaterialShader: ViewModifier {
    let tintColor: Color
    private let startDate = Date()
    
    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1/30)) { timeline in
            content.visualEffect { content, proxy in
                content
                    .colorEffect(
                        ShaderLibrary.macOSMaterial(
                            .float2(proxy.size),
                            .float(timeline.date.timeIntervalSince(startDate)),
                            .float4(
                                Float(tintColor.cgColor?.components?[0] ?? 1),
                                Float(tintColor.cgColor?.components?[1] ?? 1),
                                Float(tintColor.cgColor?.components?[2] ?? 1),
                                Float(tintColor.cgColor?.components?[3] ?? 1)
                            )
                        )
                    )
            }
        }
    }
}
