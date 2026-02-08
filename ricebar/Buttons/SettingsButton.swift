import SwiftUI

struct SettingsButton: View {
    @StateObject private var userSettings = UserSettings.shared
    
    var body: some View {
        DropdownButton(iconName: "gear", title: "Settings") {
            VStack(spacing: 12) {
                SettingsRow(label: "Shader Color") {
                    ColorPicker("", selection: $userSettings.shaderBaseColor)
                        .labelsHidden()
                }
                
                SettingsRow(label: "Background") {
                    ColorPicker("", selection: $userSettings.backgroundColor)
                        .labelsHidden()
                }
            }
        }
    }
}

struct SettingsRow<Content: View>: View {
    let label: String
    let content: () -> Content
    
    init(label: String, @ViewBuilder content: @escaping () -> Content) {
        self.label = label
        self.content = content
    }
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.defaultAccent)
            Spacer()
            content()
        }
    }
} 