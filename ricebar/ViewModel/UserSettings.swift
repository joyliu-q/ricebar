import SwiftUI
import Combine

struct ButtonConfig {
    let displayName: String
    let iconName: String
    let helpDescription: String
}

enum MenuBarButton: String, CaseIterable, Codable, Identifiable {
    case battery, weather, time, cpu, activityMonitor
    case reminders, wifi, sparkles, game
    
    var id: String { rawValue }
    
    private static let configs: [MenuBarButton: ButtonConfig] = [
        .battery: ButtonConfig(
            displayName: "Battery",
            iconName: "battery.100",
            helpDescription: "Shows battery percentage and charging status"
        ),
        .weather: ButtonConfig(
            displayName: "Weather",
            iconName: "cloud.sun",
            helpDescription: "Displays current temperature and weather conditions"
        ),
        .time: ButtonConfig(
            displayName: "Time",
            iconName: "clock",
            helpDescription: "Shows the current time"
        ),
        .cpu: ButtonConfig(
            displayName: "CPU",
            iconName: "cpu",
            helpDescription: "Displays CPU usage percentage"
        ),
        .activityMonitor: ButtonConfig(
            displayName: "Activity Monitor",
            iconName: "book.and.wrench",
            helpDescription: "Opens Activity Monitor app"
        ),
        .reminders: ButtonConfig(
            displayName: "Reminders",
            iconName: "checklist",
            helpDescription: "Quick access to your reminders"
        ),
        .wifi: ButtonConfig(
            displayName: "Wi-Fi",
            iconName: "wifi",
            helpDescription: "Shows Wi-Fi info and lets you copy IP addresses"
        ),
        .sparkles: ButtonConfig(
            displayName: "Sparkles",
            iconName: "sparkles",
            helpDescription: "A fun ping/pong alert"
        ),
        .game: ButtonConfig(
            displayName: "Game",
            iconName: "gamecontroller",
            helpDescription: "Play Pong using the menubar as your paddle"
        )
    ]
    
    var config: ButtonConfig { Self.configs[self]! }
    var displayName: String { config.displayName }
    var iconName: String { config.iconName }
    var helpDescription: String { config.helpDescription }
    
    static var defaultOrder: [MenuBarButton] { allCases }
}

class UserSettings: ObservableObject {
    static let shared = UserSettings()
    
    @Published var backgroundColor: Color
    @Published var shaderBaseColor: Color
    @Published var visibleButtons: [String: Bool]
    @Published var buttonOrder: [MenuBarButton]
    
    @AppStorage("backgroundColor") private var backgroundColorData: Data = Data()
    @AppStorage("shaderBaseColor") private var shaderBaseColorData: Data = Data()
    @AppStorage("visibleButtons") private var visibleButtonsData: Data = Data()
    @AppStorage("buttonOrder") private var buttonOrderData: Data = Data()
    
    private init() {
        self._backgroundColor = Published(initialValue: .defaultPrimary)
        self._shaderBaseColor = Published(initialValue: .blue)
        
        var defaultVisible: [String: Bool] = [:]
        for button in MenuBarButton.allCases {
            defaultVisible[button.rawValue] = true
        }
        self._visibleButtons = Published(initialValue: defaultVisible)
        self._buttonOrder = Published(initialValue: MenuBarButton.defaultOrder)
        
        if let color = try? JSONDecoder().decode(Color.self, from: backgroundColorData) {
            backgroundColor = color
        }
        
        if let color = try? JSONDecoder().decode(Color.self, from: shaderBaseColorData) {
            shaderBaseColor = color
        }
        
        if let visible = try? JSONDecoder().decode([String: Bool].self, from: visibleButtonsData) {
            visibleButtons = visible
        }
        
        if let order = try? JSONDecoder().decode([MenuBarButton].self, from: buttonOrderData) {
            buttonOrder = order
        }
        
        setupObservers()
    }
    
    func isButtonVisible(_ button: MenuBarButton) -> Bool {
        visibleButtons[button.rawValue] ?? true
    }
    
    func setButtonVisible(_ button: MenuBarButton, visible: Bool) {
        visibleButtons[button.rawValue] = visible
    }
    
    func moveButton(from source: IndexSet, to destination: Int) {
        buttonOrder.move(fromOffsets: source, toOffset: destination)
    }
    
    func resetToDefaults() {
        var defaultVisible: [String: Bool] = [:]
        for button in MenuBarButton.allCases {
            defaultVisible[button.rawValue] = true
        }
        visibleButtons = defaultVisible
        buttonOrder = MenuBarButton.defaultOrder
    }
    
    func applyChanges(order: [MenuBarButton], visible: [String: Bool]) {
        buttonOrder = order
        visibleButtons = visible
    }
    
    private func setupObservers() {
        $backgroundColor.sink { [weak self] newColor in
            if let encoded = try? JSONEncoder().encode(newColor) {
                self?.backgroundColorData = encoded
            }
        }.store(in: &cancellables)
        
        $shaderBaseColor.sink { [weak self] newColor in
            if let encoded = try? JSONEncoder().encode(newColor) {
                self?.shaderBaseColorData = encoded
            }
        }.store(in: &cancellables)
        
        $visibleButtons.sink { [weak self] newVisible in
            if let encoded = try? JSONEncoder().encode(newVisible) {
                self?.visibleButtonsData = encoded
            }
        }.store(in: &cancellables)
        
        $buttonOrder.sink { [weak self] newOrder in
            if let encoded = try? JSONEncoder().encode(newOrder) {
                self?.buttonOrderData = encoded
            }
        }.store(in: &cancellables)
    }
    
    private var cancellables = Set<AnyCancellable>()
}
