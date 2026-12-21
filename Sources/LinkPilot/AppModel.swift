import AppKit
import Combine
import LinkPilotCore

struct PendingLink: Identifiable {
    let id = UUID()
    let url: URL
}

struct RoutePreview {
    let title: String
    let detail: String
    let symbol: String
    var isWarning = false
}

@MainActor
final class AppModel: ObservableObject {
    @Published var configuration = Configuration()
    @Published var profiles: [ChromeProfile] = []
    @Published var errorMessage: String?
    @Published var profileMessage: String?
    @Published var pending: [PendingLink] = []
    @Published var isOpening = false
    @Published var testURL = ""
    @Published var defaultStatus = ""
    @Published var isSettingDefault = false
    @Published var saveBlocked = false
    var showPicker: (() -> Void)?
    var showDashboard: (() -> Void)?
    private let store: ConfigurationStore
    let chromeDataURL: URL
    private var profileDirectoryAccess: URL?

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        chromeDataURL = support.appendingPathComponent("Google/Chrome", isDirectory: true)
        store = ConfigurationStore(fileURL: support.appendingPathComponent("LinkPilot/config.json"))
        do { configuration = try store.load() }
        catch {
            saveBlocked = true
            errorMessage = "Não foi possível ler a configuração. O arquivo foi preservado. Corrija-o e reabra o app. \(error.localizedDescription)"
        }
        if let bookmark = UserDefaults.standard.data(forKey: "ChromeDirectoryBookmark") {
            var stale = false
            if let directory = try? URL(resolvingBookmarkData: bookmark, options: [.withSecurityScope, .withoutUI], relativeTo: nil, bookmarkDataIsStale: &stale),
               directory.standardizedFileURL == chromeDataURL.standardizedFileURL {
                _ = directory.startAccessingSecurityScopedResource()
                profileDirectoryAccess = directory
            }
        }
        refreshProfiles()
        refreshDefaultStatus()
    }

    func refreshProfiles() {
        do {
            profiles = try ProfileDiscovery.discover(userData: profileDirectoryAccess ?? chromeDataURL)
            profileMessage = profiles.isEmpty ? "Nenhum perfil encontrado. Abra o Chrome, crie um perfil e atualize a lista." : nil
        } catch {
            profiles = []
            profileMessage = "Autorize a pasta de perfis pelo botão abaixo. O LinkPilot usa apenas os nomes e identificadores dos perfis; não precisa de acesso total ao disco."
        }
    }

    func selectChromeDirectory() {
        let panel = NSOpenPanel()
        panel.title = "Autorizar perfis do Chrome"
        panel.message = "Selecione a pasta Chrome em Biblioteca → Application Support → Google. O LinkPilot lerá apenas os nomes dos perfis e verificará as pastas existentes."
        panel.prompt = "Usar pasta Chrome"
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = chromeDataURL.deletingLastPathComponent()
        guard panel.runModal() == .OK, let directory = panel.url else { return }
        guard directory.standardizedFileURL == chromeDataURL.standardizedFileURL else {
            errorMessage = "Selecione a pasta Chrome da instalação principal: \(chromeDataURL.path)"; return
        }
        let accessed = directory.startAccessingSecurityScopedResource()
        do {
            let discovered = try ProfileDiscovery.discover(userData: directory)
            let bookmark = try directory.bookmarkData(options: [.withSecurityScope, .securityScopeAllowOnlyReadAccess], includingResourceValuesForKeys: nil, relativeTo: nil)
            if let previous = profileDirectoryAccess { previous.stopAccessingSecurityScopedResource() }
            profileDirectoryAccess = directory
            UserDefaults.standard.set(bookmark, forKey: "ChromeDirectoryBookmark")
            profiles = discovered
            profileMessage = discovered.isEmpty ? "Nenhum perfil encontrado. Abra o Chrome e atualize a lista." : nil
        } catch {
            if accessed { directory.stopAccessingSecurityScopedResource() }
            errorMessage = "Não foi possível ler os perfis: \(error.localizedDescription)"
        }
    }

    func commit(_ updated: Configuration) {
        guard !saveBlocked else {
            errorMessage = "A configuração existente está inválida. O arquivo foi preservado; corrija-o antes de salvar."
            return
        }
        do { try store.save(updated); configuration = updated }
        catch { errorMessage = "Não foi possível salvar: \(error.localizedDescription)" }
    }

    func toggleRule(_ id: UUID, enabled: Bool) {
        var updated = configuration
        guard let index = updated.rules.firstIndex(where: { $0.id == id }) else { return }
        updated.rules[index].enabled = enabled
        commit(updated)
    }

    func saveRule(_ rule: RoutingRule) {
        var updated = configuration
        if let index = updated.rules.firstIndex(where: { $0.id == rule.id }) { updated.rules[index] = rule }
        else { updated.rules.append(rule) }
        commit(updated)
    }

    func deleteRule(_ id: UUID) {
        var updated = configuration
        updated.rules.removeAll { $0.id == id }
        commit(updated)
    }

    func moveRule(_ id: UUID, offset: Int) {
        var updated = configuration
        guard let index = updated.rules.firstIndex(where: { $0.id == id }),
              updated.rules.indices.contains(index + offset) else { return }
        updated.rules.swapAt(index, index + offset)
        commit(updated)
    }

    func setFallback(_ id: String) {
        var updated = configuration
        updated.fallbackProfileID = id.isEmpty ? nil : id
        commit(updated)
    }

    func receive(_ incoming: URL) {
        do {
            let request = try OpenRequest(incoming: incoming)
            refreshProfiles()
            if let id = request.profileID {
                guard profiles.contains(where: { $0.id == id }) else { throw LinkError.invalidProfile }
                open(request.url, in: id)
            } else if request.forcePicker {
                enqueue(request.url)
            } else {
                switch Router.decide(request.url, configuration: configuration, profiles: profiles) {
                case .profile(let id, _): open(request.url, in: id)
                case .ask: enqueue(request.url)
                }
            }
        } catch { errorMessage = error.localizedDescription; showDashboard?() }
    }

    var routePreview: RoutePreview {
        do {
            let url = try WebLink.parse(testURL)
            let decision = Router.decide(url, configuration: configuration, profiles: profiles)
            let ruleID: UUID?
            let destination: String?
            switch decision {
            case .profile(let id, let matchedID): destination = id; ruleID = matchedID
            case .ask(let matchedID): destination = nil; ruleID = matchedID
            }
            let rule = configuration.rules.first { $0.id == ruleID }
            let reason = rule.map { "Regra: \($0.name). A primeira regra habilitada que combinar vence." }
                ?? "Nenhuma regra combinou. Usando o destino padrão."
            if let destination {
                return RoutePreview(title: "Abrir com \(profileName(destination))", detail: reason, symbol: "person.crop.circle")
            }
            let desiredProfile = rule.map { $0.profileID } ?? configuration.fallbackProfileID
            if let desiredProfile {
                return RoutePreview(title: "Perguntar qual perfil usar",
                                    detail: "\(reason) O perfil \(desiredProfile) está indisponível.",
                                    symbol: "exclamationmark.circle", isWarning: true)
            }
            return RoutePreview(title: "Perguntar qual perfil usar", detail: reason, symbol: "questionmark.circle")
        } catch {
            return RoutePreview(title: "Confira o endereço", detail: error.localizedDescription,
                                symbol: "exclamationmark.circle", isWarning: true)
        }
    }

    func openTest() {
        do { receive(try WebLink.parse(testURL)) }
        catch { errorMessage = error.localizedDescription }
    }

    func openClipboard() {
        guard let text = NSPasteboard.general.string(forType: .string) else {
            errorMessage = "A área de transferência não contém um endereço."; showDashboard?(); return
        }
        do { enqueue(try WebLink.parse(text)) }
        catch { errorMessage = error.localizedDescription; showDashboard?() }
    }

    private func enqueue(_ url: URL) {
        guard pending.count < 20 else {
            errorMessage = "Há 20 links aguardando. Abra ou cancele os links antes de receber mais."; showDashboard?(); return
        }
        pending.append(PendingLink(url: url))
        showPicker?()
    }

    func choose(_ profile: ChromeProfile, remember: Bool) {
        guard !isOpening, let item = pending.first else { return }
        isOpening = true
        open(item.url, in: profile.id) { [weak self] succeeded in
            guard let self else { return }
            self.isOpening = false
            if succeeded {
                if remember, let host = item.url.host {
                    var updated = self.configuration
                    do {
                        try updated.remember(host: host, profileID: profile.id)
                        self.commit(updated)
                    } catch { self.errorMessage = error.localizedDescription }
                }
                self.pending.removeAll { $0.id == item.id }
            }
        }
    }

    func dismissPending() { if !isOpening && !pending.isEmpty { pending.removeFirst() } }

    func open(_ url: URL, in profileID: String, completion: ((Bool) -> Void)? = nil) {
        guard profiles.contains(where: { $0.id == profileID }) else {
            errorMessage = LinkError.invalidProfile.localizedDescription; completion?(false); showDashboard?(); return
        }
        guard let chrome = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.Chrome") else {
            errorMessage = "Google Chrome não foi encontrado em Aplicativos."; completion?(false); showDashboard?(); return
        }
        do {
            let options = NSWorkspace.OpenConfiguration()
            options.arguments = try ChromeLaunch.arguments(url: url, profileID: profileID)
            options.createsNewApplicationInstance = true
            options.activates = true
            options.addsToRecentItems = false
            NSWorkspace.shared.openApplication(at: chrome, configuration: options) { [weak self] _, error in
                Task { @MainActor in
                    if let error {
                        self?.errorMessage = "Não foi possível abrir o Chrome: \(error.localizedDescription)"
                        self?.showDashboard?()
                        completion?(false)
                    } else { completion?(true) }
                }
            }
        } catch { errorMessage = error.localizedDescription; completion?(false); showDashboard?() }
    }

    func refreshDefaultStatus() {
        let isDefault = ["http", "https"].allSatisfy { scheme in
            guard let url = URL(string: "\(scheme)://example.com"),
                  let handler = NSWorkspace.shared.urlForApplication(toOpen: url) else { return false }
            return handler.standardizedFileURL == Bundle.main.bundleURL.standardizedFileURL
        }
        defaultStatus = isDefault ? "Ativo como navegador padrão" : "Pronto para testar · ainda não é o padrão"
    }

    func makeDefault() {
        guard !isSettingDefault else { return }
        isSettingDefault = true
        defaultStatus = "Solicitando alteração ao macOS…"
        Task {
            defer { isSettingDefault = false }
            do {
                for scheme in ["http", "https"] {
                    try await NSWorkspace.shared.setDefaultApplication(at: Bundle.main.bundleURL, toOpenURLsWithScheme: scheme)
                }
                refreshDefaultStatus()
            } catch { errorMessage = "A alteração não foi concluída: \(error.localizedDescription)"; refreshDefaultStatus() }
        }
    }

    func openHTMLDocument(_ url: URL) {
        // This is exclusively the OS document-open path. The custom protocol
        // and terminal web-link parser continue rejecting all file: URLs.
        guard url.isFileURL, url.host == nil || url.host == "" || url.host == "localhost",
              url.query == nil, url.fragment == nil,
              ["html", "htm", "xhtml"].contains(url.pathExtension.lowercased()),
              (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
              let chrome = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.google.Chrome") else {
            errorMessage = "Somente documentos HTML locais podem ser encaminhados ao Chrome."; showDashboard?(); return
        }
        let scoped = url.startAccessingSecurityScopedResource()
        let options = NSWorkspace.OpenConfiguration()
        options.addsToRecentItems = false
        NSWorkspace.shared.open([url], withApplicationAt: chrome, configuration: options) { [weak self] _, error in
            if scoped { url.stopAccessingSecurityScopedResource() }
            if let error {
                Task { @MainActor in
                    self?.errorMessage = "Não foi possível abrir o documento: \(error.localizedDescription)"
                    self?.showDashboard?()
                }
            }
        }
    }

    func profileName(_ id: String?) -> String {
        guard let id else { return "Perguntar ao abrir" }
        return profiles.first(where: { $0.id == id })?.name ?? "Perfil indisponível (\(id))"
    }

    func revealConfiguration() {
        NSWorkspace.shared.activateFileViewerSelecting([store.fileURL.deletingLastPathComponent()])
    }
}
