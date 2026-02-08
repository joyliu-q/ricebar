import SwiftUI

class PongGame: ObservableObject {
    static let shared = PongGame()
    
    @Published var ballPosition: CGPoint = CGPoint(x: 400, y: 300)
    @Published var ballVelocity: CGPoint = CGPoint(x: 5, y: -5)
    @Published var score: Int = 0
    @Published var isGameOver: Bool = false
    
    private let maxSpeed: CGFloat = 80.0
    private let minSpeed: CGFloat = 16.0
    private let speedIncrease: CGFloat = 1.05
    private let maxBounceAngle: CGFloat = .pi / 3 // 60 degrees
    
    var timer: Timer?
    var paddlePosition: CGFloat = 0
    
    func startGame() {
        isGameOver = false
        score = 0
        ballPosition = CGPoint(x: 400, y: 300)
        ballVelocity = CGPoint(x: 5, y: -5)
        PopoverManager.shared.move(percentage: 0.5)
        PopoverManager.shared.setupKeyboardMonitor()
        
        // Initialize with random angle between -45 and 45 degrees
        let angle = CGFloat.random(in: -(.pi/4)...(.pi/4))
        let speed = minSpeed
        ballVelocity = CGPoint(
            x: speed * cos(angle),
            y: -speed * sin(angle)
        )
        
        timer = Timer.scheduledTimer(withTimeInterval: 1/60, repeats: true) { [weak self] _ in
            self?.updateBall()
        }
    }
    
    func updateBall() {
        ballPosition.x += ballVelocity.x
        ballPosition.y += ballVelocity.y
        
        let screenFrame = NSScreen.main?.frame ?? .zero
        
        if ballPosition.x <= 0 || ballPosition.x >= screenFrame.width {
            ballVelocity.x *= -1
        }
        
        if ballPosition.y >= screenFrame.height {
            ballVelocity.y *= -1
        }
        
        if ballPosition.y <= 50 {
            let paddleWidth: CGFloat = screenFrame.width / 2 - 105
            if abs(ballPosition.x - paddlePosition) < paddleWidth/2 {
                ballVelocity.y *= -1
                score += 1
                ballVelocity.x *= 1.1
                ballVelocity.y *= 1.1
            } else if ballPosition.y <= 0 {
                endGame()
            }
        }
    }
    
    func endGame() {
        timer?.invalidate()
        timer = nil
        isGameOver = true
        PopoverManager.shared.removeKeyboardMonitor()
    }
    
    func updatePaddlePosition(_ position: CGFloat) {
        paddlePosition = position
    }
}

struct PongView: View {
    @ObservedObject private var game = PongGame.shared
    @ObservedObject private var settings = UserSettings.shared
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var retryHovered = false
    @State private var quitHovered = false
    
    private var accentColor: Color { settings.shaderBaseColor }
    private var accentColorLighter: Color { accentColor.lighter() }
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [accentColorLighter, accentColor],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: 12
                            )
                        )
                        .frame(width: 14, height: 14)
                    Circle()
                        .strokeBorder(Color.white, lineWidth: 2)
                        .frame(width: 14, height: 14)
                }
                .shadow(color: .black.opacity(0.8), radius: 4, x: 0, y: 0)
                .shadow(color: .white.opacity(0.6), radius: 8, x: 0, y: 0)
                .shadow(color: accentColor.opacity(0.5), radius: 12, x: 0, y: 0)
                .position(game.ballPosition)
                
                if game.isGameOver {
                    VStack(spacing: 20) {
                        Text("GAME OVER")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.5))
                            .tracking(4)
                        
                        Text("\(game.score)")
                            .font(.system(size: 72, weight: .heavy, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [accentColorLighter, accentColor],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: accentColor.opacity(0.5), radius: 20, x: 0, y: 0)
                        
                        Text("POINTS")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.4))
                            .tracking(6)
                        
                        HStack(spacing: 12) {
                            Button {
                                game.startGame()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "arrow.counterclockwise")
                                        .font(.system(size: 12, weight: .bold))
                                    Text("Retry")
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundColor(.white)
                                .frame(width: 90, height: 34)
                                .background(
                                    LinearGradient(
                                        colors: [accentColorLighter, accentColor],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(8)
                                .drawingGroup()
                                .hoverShimmer(isHovered: retryHovered)
                                .scaleEffect(retryHovered ? 1.05 : 1.0)
                                .shadow(color: accentColor.opacity(retryHovered ? 0.6 : 0), radius: 12, x: 0, y: 0)
                            }
                            .buttonStyle(.plain)
                            .onHover { hovering in
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    retryHovered = hovering
                                }
                            }
                            
                            Button {
                                game.endGame()
                                if let window = NSApp.windows.first(where: { $0.title == "Pong" }) {
                                    window.isReleasedWhenClosed = false
                                    window.close()
                                }
                                PopoverManager.shared.resetPosition()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 11, weight: .bold))
                                    Text("Quit")
                                        .font(.system(size: 13, weight: .semibold))
                                }
                                .foregroundColor(.white.opacity(quitHovered ? 0.9 : 0.6))
                                .frame(width: 90, height: 34)
                                .background(Color.white.opacity(quitHovered ? 0.2 : 0.1))
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.white.opacity(quitHovered ? 0.3 : 0.1), lineWidth: 1)
                                )
                                .drawingGroup()
                                .hoverShimmer(isHovered: quitHovered)
                                .scaleEffect(quitHovered ? 1.05 : 1.0)
                            }
                            .buttonStyle(.plain)
                            .onHover { hovering in
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    quitHovered = hovering
                                }
                            }
                        }
                        .padding(.top, 8)
                    }
                    .padding(.horizontal, 36)
                    .padding(.vertical, 28)
                    .glassCard()
                    .shadow(color: accentColor.opacity(0.15), radius: 30, x: 0, y: 0)
                    .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
                } else {
                    VStack(alignment: .center) {
                        HStack(alignment: .center) {
                            Text("Score: \(game.score)")
                            .font(.title3)
                            .foregroundColor(.white)
                        }
                        .padding(12)
                        .frame(minWidth: 100)
                        .background(DEFAULT_BACKGROUND.timeVaryingShader().drawingGroup())
                        .cornerRadius(16)
                        .shadow(radius: 10)
                    }
                    .padding(24)
                    .position(x: geometry.size.width - 100, y: 50)
                        
                }
            }
        }
        .onAppear {
            game.startGame()
        }
    }
    
    static func updatePaddlePosition(_ position: CGFloat) {
        PongGame.shared.updatePaddlePosition(position)
    }
} 
