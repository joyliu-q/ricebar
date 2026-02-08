import SwiftUI
import UniformTypeIdentifiers

extension UTType {
    static let menuBarButton = UTType(exportedAs: "com.ricebar.menubarbutton")
}

struct StoreModal: View {
    @ObservedObject private var userSettings = UserSettings.shared
    weak var window: NSWindow?
    
    @State private var tempOrder: [MenuBarButton]
    @State private var tempVisible: [String: Bool]
    @State private var draggingButton: MenuBarButton?
    @State private var dropTargetIndex: Int?
    @State private var hoveredButton: MenuBarButton?
    
    init(window: NSWindow? = nil) {
        self.window = window
        let settings = UserSettings.shared
        _tempOrder = State(initialValue: settings.buttonOrder)
        _tempVisible = State(initialValue: settings.visibleButtons)
    }
    
    private var visibleButtons: [MenuBarButton] {
        tempOrder.filter { tempVisible[$0.rawValue] ?? true }
    }
    
    private var hiddenButtons: [MenuBarButton] {
        MenuBarButton.allCases.filter { !(tempVisible[$0.rawValue] ?? true) }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button {
                    window?.close()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.5))
                }
                .buttonStyle(.plain)
                .padding(12)
            }
            
            ScrollView {
                VStack(spacing: 20) {
                    demoMenuBar
                    iconStore
                    colorSettings
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            
            buttonBar
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
                .background(Color.black.opacity(0.3))
        }
        .frame(width: 480, height: 540)
        .background(
            DEFAULT_BACKGROUND
                .timeVaryingShader()
                .noiseGrain()
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.5), radius: 20, x: 0, y: 10)
    }
    
    private var demoMenuBar: some View {
        SettingsSection(title: "Menu Bar") {
            VStack(spacing: 12) {
                DemoMenuBarView(
                    buttons: visibleButtons,
                    tempOrder: $tempOrder,
                    tempVisible: $tempVisible,
                    draggingButton: $draggingButton,
                    dropTargetIndex: $dropTargetIndex,
                    hoveredButton: $hoveredButton
                )
                
                Group {
                    if let hovered = hoveredButton {
                        HStack(spacing: 6) {
                            Image(systemName: "info.circle")
                                .font(.system(size: 10))
                            Text(hovered.helpDescription)
                                .font(.system(size: 11))
                        }
                        .foregroundColor(.white.opacity(0.6))
                    } else {
                        Text("Click icons to show/hide • Drag to reorder")
                            .font(.system(size: 11))
                            .foregroundColor(.white.opacity(0.4))
                    }
                }
                .frame(height: 16)
                .animation(.easeInOut(duration: 0.15), value: hoveredButton)
            }
        }
    }
    
    private var colorSettings: some View {
        SettingsSection(title: "Appearance") {
            VStack(spacing: 0) {
                SettingsRow(label: "Accent Color", subtitle: "Shader and highlights") {
                    CompactColorPicker(selection: $userSettings.shaderBaseColor)
                }
            }
        }
    }
    
    private var iconStore: some View {
        SettingsSection(title: "Hidden Icons") {
            IconStoreView(
                hiddenButtons: hiddenButtons,
                tempOrder: $tempOrder,
                tempVisible: $tempVisible,
                draggingButton: $draggingButton,
                hoveredButton: $hoveredButton
            )
        }
    }
    
    private var buttonBar: some View {
        HStack(spacing: 16) {
            Button {
                var defaultVisible: [String: Bool] = [:]
                for button in MenuBarButton.allCases {
                    defaultVisible[button.rawValue] = true
                }
                tempVisible = defaultVisible
                tempOrder = MenuBarButton.defaultOrder
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 11))
                    Text("Reset to Default")
                        .font(.system(size: 12))
                }
            }
            .buttonStyle(.borderless)
            .foregroundColor(.white.opacity(0.6))
            
            Spacer()
            
            Button("Cancel") {
                window?.close()
            }
            .buttonStyle(.borderless)
            .foregroundColor(.white.opacity(0.8))
            
            Button("Save") {
                userSettings.applyChanges(order: tempOrder, visible: tempVisible)
                window?.close()
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
        }
    }
}

struct DemoMenuBarView: View {
    let buttons: [MenuBarButton]
    @Binding var tempOrder: [MenuBarButton]
    @Binding var tempVisible: [String: Bool]
    @Binding var draggingButton: MenuBarButton?
    @Binding var dropTargetIndex: Int?
    @Binding var hoveredButton: MenuBarButton?
    
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(buttons.enumerated()), id: \.element.id) { index, button in
                HStack(spacing: 0) {
                    DropZone(index: index, dropTargetIndex: $dropTargetIndex)
                    
                    DraggableIcon(
                        button: button,
                        tempOrder: $tempOrder,
                        tempVisible: $tempVisible,
                        draggingButton: $draggingButton,
                        dropTargetIndex: $dropTargetIndex,
                        isInBar: true,
                        hoveredButton: $hoveredButton
                    )
                }
            }
            
            DropZone(index: buttons.count, dropTargetIndex: $dropTargetIndex)
            
            Spacer()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        .frame(height: 36)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.black.opacity(0.3))
        )
        .onDrop(of: [.text], delegate: BarDropDelegate(
            tempOrder: $tempOrder,
            tempVisible: $tempVisible,
            draggingButton: $draggingButton,
            dropTargetIndex: $dropTargetIndex
        ))
    }
}

struct DropZone: View {
    let index: Int
    @Binding var dropTargetIndex: Int?
    
    var body: some View {
        Rectangle()
            .fill(dropTargetIndex == index ? Color.blue : Color.clear)
            .frame(width: dropTargetIndex == index ? 3 : 6, height: 20)
            .animation(.easeInOut(duration: 0.15), value: dropTargetIndex)
    }
}

struct DraggableIcon: View {
    let button: MenuBarButton
    @Binding var tempOrder: [MenuBarButton]
    @Binding var tempVisible: [String: Bool]
    @Binding var draggingButton: MenuBarButton?
    @Binding var dropTargetIndex: Int?
    let isInBar: Bool
    @Binding var hoveredButton: MenuBarButton?
    @State private var isHovered = false
    
    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: button.iconName)
                .font(.system(size: isInBar ? 13 : 16))
                .foregroundColor(.white)
            
            if !isInBar {
                Text(button.displayName)
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.6))
                    .lineLimit(1)
            }
        }
        .frame(width: isInBar ? 28 : 64, height: isInBar ? 24 : 48)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(isHovered ? Color.white.opacity(isInBar ? 0.15 : 0.1) : Color.clear)
        )
        .opacity(draggingButton == button ? 0.4 : 1.0)
        .scaleEffect(isHovered ? 1.05 : 1.0)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
            if hovering {
                hoveredButton = button
            } else if hoveredButton == button {
                hoveredButton = nil
            }
        }
        .onTapGesture {
            withAnimation(.easeOut(duration: 0.2)) {
                if isInBar {
                    tempVisible[button.rawValue] = false
                } else {
                    tempVisible[button.rawValue] = true
                    if !tempOrder.contains(button) {
                        tempOrder.append(button)
                    }
                }
            }
        }
        .onDrag {
            draggingButton = button
            return NSItemProvider(object: button.rawValue as NSString)
        }
    }
}

struct IconStoreView: View {
    let hiddenButtons: [MenuBarButton]
    @Binding var tempOrder: [MenuBarButton]
    @Binding var tempVisible: [String: Bool]
    @Binding var draggingButton: MenuBarButton?
    @Binding var hoveredButton: MenuBarButton?
    
    let columns = [GridItem(.adaptive(minimum: 70), spacing: 8)]
    
    var body: some View {
        Group {
            if hiddenButtons.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "tray")
                            .font(.system(size: 20))
                            .foregroundColor(.white.opacity(0.3))
                        Text("All icons visible")
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.3))
                    }
                    .padding(.vertical, 16)
                    Spacer()
                }
            } else {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(hiddenButtons) { button in
                        DraggableIcon(
                            button: button,
                            tempOrder: $tempOrder,
                            tempVisible: $tempVisible,
                            draggingButton: $draggingButton,
                            dropTargetIndex: .constant(nil),
                            isInBar: false,
                            hoveredButton: $hoveredButton
                        )
                    }
                }
            }
        }
        .frame(minHeight: 60)
        .onDrop(of: [.text], delegate: StoreDropDelegate(
            tempOrder: $tempOrder,
            tempVisible: $tempVisible,
            draggingButton: $draggingButton
        ))
    }
}

struct BarDropDelegate: DropDelegate {
    @Binding var tempOrder: [MenuBarButton]
    @Binding var tempVisible: [String: Bool]
    @Binding var draggingButton: MenuBarButton?
    @Binding var dropTargetIndex: Int?
    
    func dropEntered(info: DropInfo) {
        guard draggingButton != nil else { return }
        updateDropIndex(info: info)
    }
    
    func dropUpdated(info: DropInfo) -> DropProposal? {
        updateDropIndex(info: info)
        return DropProposal(operation: .move)
    }
    
    private func updateDropIndex(info: DropInfo) {
        let visibleButtons = tempOrder.filter { tempVisible[$0.rawValue] ?? true }
        let slotWidth: CGFloat = 32
        let padding: CGFloat = 12
        let x = info.location.x - padding
        
        var index = Int(x / slotWidth)
        index = max(0, min(index, visibleButtons.count))
        
        if let dragging = draggingButton,
           let currentIndex = visibleButtons.firstIndex(of: dragging) {
            if index > currentIndex {
                index = min(index, visibleButtons.count)
            }
        }
        
        dropTargetIndex = index
    }
    
    func dropExited(info: DropInfo) {
        dropTargetIndex = nil
    }
    
    func performDrop(info: DropInfo) -> Bool {
        guard let dragging = draggingButton,
              let targetIndex = dropTargetIndex else {
            cleanup()
            return false
        }
        
        let wasVisible = tempVisible[dragging.rawValue] ?? true
        
        if !wasVisible {
            tempVisible[dragging.rawValue] = true
            
            if !tempOrder.contains(dragging) {
                tempOrder.append(dragging)
            }
        }
        
        let visibleButtons = tempOrder.filter { tempVisible[$0.rawValue] ?? true }
        
        if let currentVisibleIndex = visibleButtons.firstIndex(of: dragging) {
            guard let currentOrderIndex = tempOrder.firstIndex(of: dragging) else {
                cleanup()
                return false
            }
            
            tempOrder.remove(at: currentOrderIndex)
            
            let clampedTarget = min(targetIndex, visibleButtons.count - 1)
            
            if clampedTarget >= visibleButtons.count - 1 {
                let lastVisibleButton = visibleButtons.filter { $0 != dragging }.last
                if let last = lastVisibleButton, let lastIndex = tempOrder.firstIndex(of: last) {
                    tempOrder.insert(dragging, at: lastIndex + 1)
                } else {
                    tempOrder.append(dragging)
                }
            } else {
                var insertIndex = 0
                var visibleCount = 0
                for (i, btn) in tempOrder.enumerated() {
                    if tempVisible[btn.rawValue] ?? true {
                        if visibleCount == clampedTarget {
                            insertIndex = i
                            break
                        }
                        visibleCount += 1
                    }
                    insertIndex = i + 1
                }
                tempOrder.insert(dragging, at: min(insertIndex, tempOrder.count))
            }
        } else {
            var insertIndex = 0
            var visibleCount = 0
            let adjustedTarget = min(targetIndex, visibleButtons.count)
            
            for (i, btn) in tempOrder.enumerated() {
                if tempVisible[btn.rawValue] ?? true {
                    if visibleCount == adjustedTarget {
                        insertIndex = i
                        break
                    }
                    visibleCount += 1
                }
                insertIndex = i + 1
            }
            
            if let existingIndex = tempOrder.firstIndex(of: dragging) {
                tempOrder.remove(at: existingIndex)
                if existingIndex < insertIndex {
                    insertIndex -= 1
                }
            }
            tempOrder.insert(dragging, at: min(insertIndex, tempOrder.count))
        }
        
        cleanup()
        return true
    }
    
    private func cleanup() {
        draggingButton = nil
        dropTargetIndex = nil
    }
}

struct StoreDropDelegate: DropDelegate {
    @Binding var tempOrder: [MenuBarButton]
    @Binding var tempVisible: [String: Bool]
    @Binding var draggingButton: MenuBarButton?
    
    func performDrop(info: DropInfo) -> Bool {
        guard let dragging = draggingButton else { return false }
        
        tempVisible[dragging.rawValue] = false
        draggingButton = nil
        return true
    }
    
    func dropUpdated(info: DropInfo) -> DropProposal? {
        return DropProposal(operation: .move)
    }
}

struct SettingsSection<Content: View>: View {
    let title: String
    let content: () -> Content
    
    init(title: String, @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.content = content
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(0.7))
                .padding(.leading, 4)
            
            content()
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.black.opacity(0.25))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        }
    }
}

struct CompactColorPicker: NSViewRepresentable {
    @Binding var selection: Color
    
    func makeNSView(context: Context) -> NSColorWell {
        let colorWell = NSColorWell(style: .minimal)
        colorWell.color = NSColor(selection)
        colorWell.target = context.coordinator
        colorWell.action = #selector(Coordinator.colorChanged(_:))
        return colorWell
    }
    
    func updateNSView(_ nsView: NSColorWell, context: Context) {
        nsView.color = NSColor(selection)
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection)
    }
    
    class Coordinator: NSObject {
        var selection: Binding<Color>
        
        init(selection: Binding<Color>) {
            self.selection = selection
        }
        
        @objc func colorChanged(_ sender: NSColorWell) {
            selection.wrappedValue = Color(nsColor: sender.color)
        }
    }
}

struct SettingsRow<Content: View>: View {
    let label: String
    let subtitle: String?
    let content: () -> Content
    
    init(label: String, subtitle: String? = nil, @ViewBuilder content: @escaping () -> Content) {
        self.label = label
        self.subtitle = subtitle
        self.content = content
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 13))
                    .foregroundColor(.white)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            Spacer()
            content()
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 8)
    }
}

#Preview {
    StoreModal()
}
