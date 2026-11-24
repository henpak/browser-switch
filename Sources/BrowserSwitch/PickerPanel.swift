#if canImport(AppKit)
import AppKit
import BrowserSwitchCore
import SwiftUI

/// Shows the profile picker and reports the user's choice. One panel at a time: a new request
/// cancels the open one.
@MainActor
final class PickerController {
    private var panel: PickerPanel?

    func show(_ state: PickerState, completion: @escaping (PickerResult) -> Void) {
        panel?.dismiss()
        let model = PickerModel(state: state)
        let panel = PickerPanel(model: model)
        model.onChoose = { [weak self, weak panel] result in
            panel?.dismiss()
            self?.panel = nil
            completion(result)
        }
        model.onCancel = { [weak self, weak panel] in
            Log.event("picker cancelled")
            panel?.dismiss()
            self?.panel = nil
        }
        self.panel = panel
        panel.present(at: NSEvent.mouseLocation)
    }
}

/// Observable wrapper around `PickerState` for the SwiftUI view.
@MainActor
final class PickerModel: ObservableObject {
    @Published var state: PickerState
    var onChoose: (PickerResult) -> Void = { _ in }
    var onCancel: () -> Void = {}

    init(state: PickerState) {
        self.state = state
    }

    func choose(_ profile: BraveProfile) {
        onChoose(state.choose(profile))
    }

    func copyURL() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(state.url.absoluteString, forType: .string)
    }
}

/// Floating panel that takes keyboard input without activating BrowserSwitch, so the app the link
/// came from stays in front.
final class PickerPanel: NSPanel {
    private let model: PickerModel
    private var dismissed = false

    init(model: PickerModel) {
        self.model = model
        super.init(contentRect: .zero, styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isReleasedWhenClosed = false
        hidesOnDeactivate = false

        let hosting = NSHostingView(rootView: PickerView(model: model))
        hosting.setFrameSize(hosting.fittingSize)
        contentView = hosting
        setContentSize(hosting.fittingSize)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Shows the panel with its top-left corner at `point`, kept inside the screen under it.
    func present(at point: NSPoint) {
        let screen = NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) } ?? NSScreen.main
        var origin = NSPoint(x: point.x, y: point.y - frame.height)
        if let visible = screen?.visibleFrame {
            origin.x = min(max(origin.x, visible.minX), visible.maxX - frame.width)
            origin.y = min(max(origin.y, visible.minY), visible.maxY - frame.height)
        }
        setFrameOrigin(origin)
        makeKeyAndOrderFront(nil)
    }

    func dismiss() {
        guard !dismissed else { return }
        dismissed = true
        orderOut(nil)
    }

    /// A click elsewhere takes the key status away: treat it like `Esc`.
    override func resignKey() {
        super.resignKey()
        if !dismissed { model.onCancel() }
    }

    override func cancelOperation(_ sender: Any?) {
        model.onCancel()
    }

    override func keyDown(with event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let characters = event.charactersIgnoringModifiers ?? ""

        if flags.contains(.command) {
            if characters.lowercased() == "c" { model.copyURL() } else { super.keyDown(with: event) }
            return
        }
        switch event.keyCode {
        case 53: // Esc
            model.onCancel()
        case 48: // Tab
            if flags.contains(.shift) { model.state.previousLevel() } else { model.state.nextLevel() }
        default:
            if let digit = Int(characters), let profile = model.state.profile(forDigit: digit) {
                model.choose(profile)
            } else {
                NSSound.beep()
            }
        }
    }
}

// MARK: - View

private struct PickerView: View {
    @ObservedObject var model: PickerModel

    private var state: PickerState { model.state }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let missing = state.missingProfileName {
                Label("Profil „\(missing)“ gibt es nicht mehr", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .font(.system(size: 12, weight: .semibold))
            }

            Text(highlightedURL)
                .font(.system(size: 12))
                .lineLimit(3)
                .truncationMode(.middle)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            VStack(spacing: 2) {
                ForEach(state.profiles, id: \.directory) { profile in
                    ProfileRow(
                        profile: profile,
                        digit: state.digit(for: profile),
                        isCurrentRule: state.existingRuleProfileDirectory == profile.directory
                    )
                    .onTapGesture { model.choose(profile) }
                }
            }

            Divider()

            HStack(spacing: 4) {
                ForEach(state.availableLevels, id: \.self) { level in
                    Text(level.title)
                        .font(.system(size: 11, weight: level == state.level ? .semibold : .regular))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            RoundedRectangle(cornerRadius: 5)
                                .fill(level == state.level ? Color.accentColor.opacity(0.25) : Color.clear)
                        )
                        .onTapGesture { model.state.select(level) }
                }
            }

            Text(levelExplanation)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)

            Text("1–9 öffnen · ⇥ Ebene · ⌘C URL kopieren · esc abbrechen")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
        .padding(12)
        .frame(width: 380, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.1)))
    }

    /// The full URL with its host in bold, so look-alike domains stand out.
    private var highlightedURL: AttributedString {
        let text = state.url.isFileURL ? state.url.path : state.url.absoluteString
        var attributed = AttributedString(text)
        if let host = state.host,
           let range = attributed.range(of: host, options: .caseInsensitive) {
            attributed[range].font = .system(size: 12, weight: .bold)
        }
        return attributed
    }

    private var levelExplanation: String {
        if let pattern = state.patternPreview {
            var text = "Merken für \(pattern)"
            if let rule = state.existingRule, state.missingProfileName == nil, PickerLevel(rule.level) == state.level {
                text += " (ersetzt bestehende Regel)"
            }
            return text
        }
        if state.availableLevels == [.once] {
            return state.host == nil ? "Dateien werden nicht gemerkt" : "Login-Seite: wird nicht gemerkt"
        }
        return "Nur dieses Mal, es wird nichts gespeichert"
    }
}

private struct ProfileRow: View {
    let profile: BraveProfile
    let digit: Int?
    let isCurrentRule: Bool

    var body: some View {
        HStack(spacing: 8) {
            Text(digit.map(String.init) ?? " ")
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 12)
            Circle()
                .fill(Color(
                    red: Double(profile.color.red) / 255,
                    green: Double(profile.color.green) / 255,
                    blue: Double(profile.color.blue) / 255
                ))
                .frame(width: 10, height: 10)
            Text(profile.name)
                .font(.system(size: 13))
            Spacer()
            if isCurrentRule {
                Text("aktuelle Regel")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 4)
        .contentShape(Rectangle())
    }
}

private extension PickerLevel {
    var title: String {
        switch self {
        case .once: "Nur einmal"
        case .link: "Dieser Link"
        case .host: "Host"
        case .domain: "Ganze Domain"
        }
    }
}
#endif
