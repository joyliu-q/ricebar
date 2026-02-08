//
//  MenuBarView.swift
//  ricebar
//
//  Created by Joy Liu on 11/9/24.
//
import SwiftUI

struct MenuBarView: View {
    let onDismiss: () -> Void
    @ObservedObject private var userSettings = UserSettings.shared
    
    @State private var showPing = false
    @State private var batteryPercentage = SystemInfoProvider.getBatteryPercentage()
    @State private var cpuUtilization = SystemInfoProvider.getCPUUtilization()
    @State private var isCharging = SystemInfoProvider.isCharging()
    @State private var wifiDropdownExpanded = false
    @State private var wifiData = SystemInfoProvider.getWifiData()
    @State private var showPong = false
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .center) {
            HStack(alignment: .center, spacing: 20) {
                ForEach(userSettings.buttonOrder) { button in
                    if userSettings.isButtonVisible(button) {
                        buttonView(for: button)
                    }
                }
                
                StoreButton()

                Spacer()
                Button(action: onDismiss) {
                    IconView(systemName: "chevron.forward.dotted.chevron.forward", size: 14, color: .white.opacity(0.6))
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(EdgeInsets(top: 4, leading: 10, bottom: 4, trailing: 10))
            .frame(maxWidth: .infinity, minHeight: 28, alignment: .center)
            .background(
                DEFAULT_BACKGROUND
                    .timeVaryingShader()
                    .noiseGrain()
                    .innerHighlight()
                    .drawingGroup()
            )
            .cornerRadius(12)
        }
        .padding(.horizontal, 4)
        .padding(.top, 2)
        .background(.clear)
        .edgesIgnoringSafeArea(.all)
    }
    
    @ViewBuilder
    private func buttonView(for button: MenuBarButton) -> some View {
        switch button {
        case .battery:
            ZStack(alignment: .topTrailing) {
                Button(action: {}) {
                    HStack {
                        ZStack {
                            IconView(systemName: SystemInfoProvider.getBatteryIcon(for: batteryPercentage))
                            
                            if isCharging {
                                IconView(systemName: "bolt.fill", color: .blue)
                                    .offset(x: -2)
                            }
                        }
                    }.modifier(
                        ConditionalModifier(
                            condition: isCharging,
                            trueModifier: TimeVaryingShader()
                        )
                    )
                    
                    Text("\(batteryPercentage)%")
                        .foregroundColor(.white)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
        case .weather:
            WeatherButton()
            
        case .time:
            SystemInfoButton(iconName: nil, label: SystemInfoProvider.getCurrentTime())
            
        case .cpu:
            SystemInfoButton(iconName: SystemInfoProvider.getCPUIcon(for: cpuUtilization), label: "\(cpuUtilization)%")
            
        case .activityMonitor:
            ActionButton(iconName: "book.and.wrench") {
                SystemActions.openActivityMonitor()
            }
            
        case .reminders:
            ReminderButton()
            
        case .wifi:
            WifiButton(wifiData: wifiData)
            
        case .sparkles:
            ActionButton(iconName: "sparkles") {
                showPing = true
            }
            .alert(isPresented: $showPing) {
                Alert(title: Text("Ping"), message: Text("Pong"), dismissButton: .default(Text("OK")))
            }
            
        case .game:
            ActionButton(iconName: "gamecontroller") {
                showPong = true
                PopoverManager.shared.showPongWindow()
            }
        }
    }
}

struct SystemInfoButton: View {
    let iconName: String?
    let label: String

    var body: some View {
        Button(action: {}) {
            HStack {
                if let iconName {
                    IconView(systemName: iconName)
                }
                Text(label)
                    .foregroundColor(.white)
            }
            .hoverable(scale: 1.05)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct ActionButton: View {
    let iconName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            IconView(systemName: iconName)
                .hoverable()
        }
        .buttonStyle(PlainButtonStyle())
    }
}

#Preview {
    MenuBarView {}
}
