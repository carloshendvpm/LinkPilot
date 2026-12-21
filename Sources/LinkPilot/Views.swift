import AppKit
import SwiftUI
import LinkPilotCore

// Select the property wrapper explicitly: newer SDKs also declare a State macro
// whose plugin is not shipped with Command Line Tools.
typealias ViewState<Value> = SwiftUI.State<Value>

private let pilotBlue = Color(red: 0.23, green: 0.35, blue: 0.85)

enum DashboardSection: CaseIterable {
    case routes, profiles, guide

    var title: LocalizedStringKey {
        switch self {
        case .routes: return "Routes"
        case .profiles: return "Profiles"
        case .guide: return "How to Use"
        }
    }

    var symbol: String {
        switch self {
        case .routes: return "point.topleft.down.to.point.bottomright.curvepath"
        case .profiles: return "person.crop.rectangle.stack"
        case .guide: return "sparkle.magnifyingglass"
        }
    }

    var headline: LocalizedStringKey {
        switch self {
        case .routes: return "Every link, in the right place."
        case .profiles: return "Your profiles. Your choices."
        case .guide: return "A simpler routine."
        }
    }

    var subtitle: LocalizedStringKey {
        switch self {
        case .routes: return "Choose once. Let the rules handle the rest."
        case .profiles: return "Profiles found in the main Google Chrome installation."
        case .guide: return "LinkPilot receives the address and opens the profile you choose."
        }
    }
}

struct DashboardView: View {
    @ObservedObject var model: AppModel
    @ViewState private var section = DashboardSection.routes
    @ViewState private var editingRule: RoutingRule?

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            VStack(alignment: .leading, spacing: 0) {
                header
                Divider().padding(.horizontal, 28)
                ScrollViewReader { scroll in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                            Color.clear.frame(height: 0).id("top")
                            switch section {
                            case .routes: routes
                            case .profiles: profiles
                            case .guide: guide
                            }
                        }.padding(28)
                    }.onAppear { DispatchQueue.main.async { scroll.scrollTo("top", anchor: .top) } }
                        .onChange(of: section) { _, _ in scroll.scrollTo("top", anchor: .top) }
                }
                Divider()
                HStack(spacing: 7) {
                    Image(systemName: "lock.shield").foregroundStyle(pilotBlue)
                    Text("On your Mac. No account, server, or link history.")
                    Spacer()
                    Text(verbatim: "v" + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")).monospacedDigit()
                }.font(.caption).foregroundStyle(.secondary).padding(.horizontal, 28).padding(.vertical, 13)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .tint(pilotBlue)
        .sheet(item: $editingRule) { rule in
            RuleEditor(rule: rule, profiles: model.profiles) { model.saveRule($0) }
        }
        .alert("We need your attention", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("Got It") { model.errorMessage = nil }
        } message: { Text(model.errorMessage ?? "") }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 28) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.triangle.branch").font(.system(size: 22, weight: .semibold)).foregroundStyle(pilotBlue)
                Text(verbatim: "LinkPilot").font(.system(size: 21, weight: .bold, design: .rounded))
            }.padding(.top, 12)
            VStack(spacing: 6) {
                ForEach(DashboardSection.allCases, id: \.self) { navigation($0) }
            }
            Spacer()
            VStack(alignment: .leading, spacing: 9) {
                Text("ONE LINK. ONE DESTINATION.").font(.system(size: 9, weight: .bold)).tracking(1.2).foregroundStyle(pilotBlue)
                Text("Work and personal life,\neach in its own profile.").font(.caption).foregroundStyle(.secondary).lineSpacing(4)
            }
        }.padding(20).frame(width: 185).background(Color(nsColor: .controlBackgroundColor))
    }

    private func navigation(_ item: DashboardSection) -> some View {
        Button { section = item } label: {
            Label(item.title, systemImage: item.symbol)
                .font(.system(size: 13, weight: section == item ? .semibold : .regular))
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 11)
                .foregroundStyle(section == item ? pilotBlue : Color.primary)
                .background(section == item ? pilotBlue.opacity(0.10) : .clear, in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(model.defaultStatus, systemImage: "circle.fill")
                    .font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                Spacer()
                Button(model.isSettingDefault ? "Waiting for macOS…" : "Set as Default", action: model.makeDefault).controlSize(.small)
                    .disabled(model.isSettingDefault)
                    .help("Asks macOS to route HTTP and HTTPS links to LinkPilot.")
            }
            Text(section.headline)
                .font(.system(size: 28, weight: .bold, design: .rounded)).tracking(-0.7)
            Text(section.subtitle)
                .font(.system(size: 12)).foregroundStyle(.secondary)
        }.padding(28)
    }

    private var routes: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Label("WHEN NO RULE MATCHES", systemImage: "arrow.turn.down.right")
                    .font(.system(size: 10, weight: .semibold)).tracking(0.8).foregroundStyle(.secondary)
                Picker("Open with", selection: Binding(get: { model.configuration.fallbackProfileID ?? "" }, set: model.setFallback)) {
                    Text("Ask which profile to use").tag("")
                    ForEach(model.profiles) { Text($0.name).tag($0.id) }
                    if let id = model.configuration.fallbackProfileID, !model.profiles.contains(where: { $0.id == id }) {
                        Text("Unavailable profile · ask").tag(id)
                    }
                }.disabled(model.saveBlocked).labelsHidden().frame(maxWidth: 310)
                Text("When in doubt, asking is the default. A removed profile also opens the picker.")
                    .font(.caption).foregroundStyle(.secondary)
            }.card()

            HStack {
                Text("Opening Rules").font(.system(size: 16, weight: .semibold))
                Text(verbatim: "\(model.configuration.rules.count)").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button {
                    editingRule = RoutingRule(name: "", host: "")
                } label: { Label("New Rule", systemImage: "plus") }
                    .buttonStyle(.borderedProminent).disabled(model.saveBlocked)
            }
            if model.configuration.rules.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "arrow.triangle.branch").font(.system(size: 32, weight: .light)).foregroundStyle(pilotBlue)
                    Text("One address, one profile.").font(.system(size: 16, weight: .semibold))
                    Text("For example: github.com → your work profile.\nFor several accounts on the same site, use “Ask when opening”.")
                        .font(.system(size: 12)).foregroundStyle(.secondary).multilineTextAlignment(.center).lineSpacing(4)
                    Button("Create First Rule") { editingRule = RoutingRule(name: "GitHub", host: "github.com") }
                        .disabled(model.saveBlocked)
                }.frame(maxWidth: .infinity).padding(.vertical, 26).card()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(model.configuration.rules.enumerated()), id: \.element.id) { index, rule in
                        ruleRow(rule, index: index)
                        if index < model.configuration.rules.count - 1 { Divider().padding(.leading, 48) }
                    }
                }.background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.07)))
                Text("The first matching rule wins. Use the arrows to adjust priority.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                Label("SIMULATE AN ADDRESS", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                    .font(.system(size: 10, weight: .semibold)).tracking(0.8).foregroundStyle(.secondary)
                HStack {
                    TextField(text: $model.testURL) { Text(verbatim: "https://github.com") }
                        .textFieldStyle(.roundedBorder)
                    Button("Open Link", action: model.openTest).disabled((try? WebLink.parse(model.testURL)) == nil)
                }
                if !model.testURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    routePreview
                }
                Text("The simulation uses the current rules. Click “Open Link” to open the address in Chrome.")
                    .font(.caption).foregroundStyle(.secondary)
            }.card()
        }
    }

    private var routePreview: some View {
        let preview = model.routePreview
        return HStack(alignment: .top, spacing: 10) {
            Image(systemName: preview.symbol)
                .foregroundStyle(preview.isWarning ? Color.orange : pilotBlue)
            VStack(alignment: .leading, spacing: 5) {
                Text(preview.title).font(.system(size: 12, weight: .semibold))
                Text(preview.detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(pilotBlue.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }

    private func ruleRow(_ rule: RoutingRule, index: Int) -> some View {
        HStack(spacing: 12) {
            Toggle("Enable \(rule.name)", isOn: Binding(get: { rule.enabled }, set: { model.toggleRule(rule.id, enabled: $0) }))
                .labelsHidden().toggleStyle(.switch).controlSize(.mini).disabled(model.saveBlocked)
            VStack(alignment: .leading, spacing: 4) {
                Text(rule.name).font(.system(size: 12, weight: .semibold))
                Text((rule.includeSubdomains ? "*." : "") + rule.host + rule.pathPrefix)
                    .font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary).lineLimit(1)
            }.opacity(rule.enabled ? 1 : 0.5)
            Spacer(minLength: 6)
            Label(model.profileName(rule.profileID), systemImage: rule.profileID == nil ? "questionmark.circle" : "person.crop.circle")
                .font(.system(size: 11)).foregroundStyle(pilotBlue).lineLimit(1).frame(maxWidth: 150)
            VStack(spacing: 3) {
                Button { model.moveRule(rule.id, offset: -1) } label: { Image(systemName: "chevron.up") }
                    .disabled(index == 0 || model.saveBlocked).help("Raise priority")
                Button { model.moveRule(rule.id, offset: 1) } label: { Image(systemName: "chevron.down") }
                    .disabled(index == model.configuration.rules.count - 1 || model.saveBlocked).help("Lower priority")
            }.font(.system(size: 8)).buttonStyle(.plain)
            Menu {
                Button("Edit Rule") { editingRule = rule }
                Button("Delete Rule", role: .destructive) { model.deleteRule(rule.id) }
            } label: { Image(systemName: "ellipsis") }.menuStyle(.borderlessButton).frame(width: 20).disabled(model.saveBlocked)
        }.padding(15)
    }

    private var profiles: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Profiles available: \(model.profiles.count)").font(.headline)
                Spacer()
                Button { model.refreshProfiles() } label: { Label("Refresh", systemImage: "arrow.clockwise") }
            }
            if let message = model.profileMessage {
                VStack(alignment: .leading, spacing: 14) {
                    Text(message).font(.callout).foregroundStyle(.secondary)
                    Button("Select Chrome Folder…", action: model.selectChromeDirectory)
                        .buttonStyle(.borderedProminent)
                }.card()
            }
            ForEach(Array(model.profiles.enumerated()), id: \.element.id) { index, profile in
                HStack(spacing: 14) {
                    ProfileAvatar(name: profile.name, index: index)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(profile.name).font(.system(size: 14, weight: .semibold))
                        Text(profile.id).font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Copy Identifier") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(profile.id, forType: .string)
                    }.controlSize(.small)
                }.card()
            }
            Text("Identifiers are used to open links from the terminal. LinkPilot reads only profile names and identifiers; it never reads passwords, cookies, or history.")
                .font(.caption).foregroundStyle(.secondary).lineSpacing(4)
        }
    }

    private var guide: some View {
        VStack(alignment: .leading, spacing: 18) {
            guideCard("01", title: "Simulate before opening", text: "Create a rule in the Routes tab and type an address in the simulator to check the destination and the matching rule. Click “Open Link” to open it for real. When the picker appears, keys 1 to 9 select the profiles.")
            guideCard("02", title: "Route external links", text: "Click “Set as Default” and confirm in macOS. Links from apps and commands that use the default browser will go through LinkPilot.")
            guideCard("03", title: "Pick a profile from the terminal", text: "Use the project’s scripts/linkpilot script. Example:\nlinkpilot --profile 'Profile 1' 'https://github.com'\nThe right identifier is in the Profiles tab.")
            guideCard("04", title: "Know where separation ends", text: "Links clicked inside Chrome stay there; this version does not intercept in-page clicks. Profiles separate sessions, but they do not isolate malware installed on the computer.")
            guideCard("05", title: "To turn it off", text: "Choose Chrome or Safari as the default browser in System Settings → Desktop & Dock. The app does not change your profiles or start at login.")
            Button("Show Configuration Folder", action: model.revealConfiguration)
        }
    }

    private func guideCard(_ number: String, title: LocalizedStringKey, text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Text(verbatim: number).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundStyle(pilotBlue).padding(.top, 2)
            VStack(alignment: .leading, spacing: 7) {
                Text(title).font(.system(size: 14, weight: .semibold))
                Text(text).font(.system(size: 12)).foregroundStyle(.secondary).lineSpacing(4).textSelection(.enabled)
            }
            Spacer(minLength: 0)
        }.card()
    }
}

struct ProfileAvatar: View {
    let name: String
    let index: Int
    private let colors: [Color] = [pilotBlue, .teal, .orange, .purple, .pink]
    var body: some View {
        Text(verbatim: String(name.prefix(1)).uppercased())
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .frame(width: 40, height: 40).foregroundStyle(colors[index % colors.count])
            .background(colors[index % colors.count].opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct RuleEditor: View {
    @Environment(\.dismiss) private var dismiss
    @ViewState var rule: RoutingRule
    let profiles: [ChromeProfile]
    let save: (RoutingRule) -> Void
    @ViewState private var validationError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 6) {
                Text(rule.host.isEmpty ? "New Route" : "Configure Route").font(.system(size: 24, weight: .bold, design: .rounded))
                Text("Set the address and the profile that will receive it.").foregroundStyle(.secondary).font(.callout)
            }
            Form {
                TextField("Name", text: $rule.name, prompt: Text("Work GitHub"))
                TextField("Domain", text: $rule.host, prompt: Text(verbatim: "github.com"))
                Toggle("Include subdomains", isOn: $rule.includeSubdomains)
                TextField("Optional path", text: $rule.pathPrefix, prompt: Text("/my-organization"))
                Picker("Open with", selection: Binding(get: { rule.profileID ?? "" }, set: { rule.profileID = $0.isEmpty ? nil : $0 })) {
                    Text("Ask when opening").tag("")
                    ForEach(profiles) { Text($0.name).tag($0.id) }
                    if let id = rule.profileID, !profiles.contains(where: { $0.id == id }) {
                        Text("Unavailable: \(id)").tag(id)
                    }
                }
                Toggle("Rule enabled", isOn: $rule.enabled)
            }.formStyle(.grouped).frame(height: 300)
            if let error = validationError { Label(error, systemImage: "exclamationmark.circle").font(.caption).foregroundStyle(.red) }
            Text("The domain is compared as a whole. github.com does not match github.com.other-site.com. Paths respect segments: /work does not match /work-extra.")
                .font(.caption).foregroundStyle(.secondary).lineSpacing(3)
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save Rule") {
                    do {
                        rule.host = try WebLink.validateHost(rule.host)
                        rule.pathPrefix = try WebLink.validatePath(rule.pathPrefix)
                        rule.name = rule.name.trimmingCharacters(in: .whitespacesAndNewlines)
                        if rule.name.isEmpty { rule.name = rule.host }
                        save(rule); dismiss()
                    } catch { validationError = error.localizedDescription }
                }.buttonStyle(.borderedProminent).keyboardShortcut(.defaultAction)
            }
        }.padding(28).frame(width: 510).tint(pilotBlue)
    }
}

struct ProfilePickerView: View {
    @ObservedObject var model: AppModel
    let close: () -> Void
    @ViewState private var remember = false

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Label { Text(verbatim: "LINKPILOT") } icon: { Image(systemName: "arrow.triangle.branch") }
                    .font(.system(size: 10, weight: .bold)).tracking(1).foregroundStyle(pilotBlue)
                Spacer()
                if model.pending.count > 1 { Text("Links in queue: \(model.pending.count)").font(.caption).foregroundStyle(.secondary) }
            }
            if let item = model.pending.first {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Where should this open?").font(.system(size: 26, weight: .bold, design: .rounded))
                    Text(verbatim: item.url.host ?? "Link").font(.system(size: 15, weight: .semibold)).textSelection(.enabled)
                    Text(verbatim: item.url.path.isEmpty ? "/" : item.url.path)
                        .font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary).lineLimit(2)
                    if item.url.scheme == "http" { Label("Unencrypted HTTP connection", systemImage: "lock.open").font(.caption).foregroundStyle(.orange) }
                }
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(Array(model.profiles.enumerated()), id: \.element.id) { index, profile in
                            profileButton(profile, index: index)
                        }
                        if model.profiles.isEmpty {
                            Text(model.profileMessage ?? String(localized: "No profiles available.")).font(.callout).foregroundStyle(.secondary)
                            Button("Select Chrome Folder…", action: model.selectChromeDirectory)
                        }
                    }
                }.frame(maxHeight: 240)
                Toggle("Always use this profile for this domain", isOn: $remember)
                    .font(.caption).disabled(model.saveBlocked || (try? WebLink.validateHost(item.url.host ?? "")) == nil)
                HStack {
                    Text(model.isOpening ? "Opening…" : "Link queries and codes are never shown or saved.")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancel") { cancel() }.keyboardShortcut(.cancelAction).disabled(model.isOpening)
                }
            } else { Text("No links waiting.") }
        }
        .padding(28).frame(width: 530).tint(pilotBlue)
        .onChange(of: model.pending.first?.id) { _, value in
            remember = false
            if value == nil { close() }
        }
    }

    @ViewBuilder
    private func profileButton(_ profile: ChromeProfile, index: Int) -> some View {
        let button = Button { model.choose(profile, remember: remember) } label: {
            HStack(spacing: 13) {
                ProfileAvatar(name: profile.name, index: index)
                VStack(alignment: .leading, spacing: 4) {
                    Text(profile.name).font(.system(size: 13, weight: .semibold))
                    Text(profile.id).font(.system(size: 10, design: .monospaced)).foregroundStyle(.secondary)
                }
                Spacer()
                if index < 9 { Text(verbatim: "\(index + 1)").font(.caption.monospaced()).foregroundStyle(.secondary) }
                Image(systemName: "arrow.up.right").font(.system(size: 12)).foregroundStyle(pilotBlue)
            }.padding(12)
                .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 11))
                .overlay(RoundedRectangle(cornerRadius: 11).strokeBorder(.primary.opacity(0.08)))
        }.buttonStyle(.plain).disabled(model.isOpening)
        if index < 9 { button.keyboardShortcut(KeyEquivalent(Character(String(index + 1))), modifiers: []) }
        else { button }
    }

    private func cancel() {
        model.dismissPending()
        if model.pending.isEmpty { close() }
    }
}

private extension View {
    func card() -> some View {
        padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.07)))
    }
}
