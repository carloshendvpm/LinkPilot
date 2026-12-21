import AppKit
import SwiftUI
import LinkPilotCore

// Select the property wrapper explicitly: newer SDKs also declare a State macro
// whose plugin is not shipped with Command Line Tools.
typealias ViewState<Value> = SwiftUI.State<Value>

private let pilotBlue = Color(red: 0.23, green: 0.35, blue: 0.85)

struct DashboardView: View {
    @ObservedObject var model: AppModel
    @ViewState private var section = "Rotas"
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
                            if section == "Rotas" { routes }
                            else if section == "Perfis" { profiles }
                            else { guide }
                        }.padding(28)
                    }.onAppear { DispatchQueue.main.async { scroll.scrollTo("top", anchor: .top) } }
                        .onChange(of: section) { _, _ in scroll.scrollTo("top", anchor: .top) }
                }
                Divider()
                HStack(spacing: 7) {
                    Image(systemName: "lock.shield").foregroundStyle(pilotBlue)
                    Text("No seu Mac. Sem conta, servidor ou histórico de links.")
                    Spacer()
                    Text("v" + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev")).monospacedDigit()
                }.font(.caption).foregroundStyle(.secondary).padding(.horizontal, 28).padding(.vertical, 13)
            }
        }
        .background(Color(nsColor: .windowBackgroundColor))
        .tint(pilotBlue)
        .sheet(item: $editingRule) { rule in
            RuleEditor(rule: rule, profiles: model.profiles) { model.saveRule($0) }
        }
        .alert("Precisamos da sua atenção", isPresented: Binding(get: { model.errorMessage != nil }, set: { if !$0 { model.errorMessage = nil } })) {
            Button("Entendi") { model.errorMessage = nil }
        } message: { Text(model.errorMessage ?? "") }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 28) {
            HStack(spacing: 10) {
                Image(systemName: "arrow.triangle.branch").font(.system(size: 22, weight: .semibold)).foregroundStyle(pilotBlue)
                Text("LinkPilot").font(.system(size: 21, weight: .bold, design: .rounded))
            }.padding(.top, 12)
            VStack(spacing: 6) {
                navigation("Rotas", symbol: "point.topleft.down.to.point.bottomright.curvepath")
                navigation("Perfis", symbol: "person.crop.rectangle.stack")
                navigation("Como usar", symbol: "sparkle.magnifyingglass")
            }
            Spacer()
            VStack(alignment: .leading, spacing: 9) {
                Text("UM LINK. UM DESTINO.").font(.system(size: 9, weight: .bold)).tracking(1.2).foregroundStyle(pilotBlue)
                Text("Trabalho e vida pessoal,\ncada um no seu perfil.").font(.caption).foregroundStyle(.secondary).lineSpacing(4)
            }
        }.padding(20).frame(width: 185).background(Color(nsColor: .controlBackgroundColor))
    }

    private func navigation(_ title: String, symbol: String) -> some View {
        Button { section = title } label: {
            Label(title, systemImage: symbol)
                .font(.system(size: 13, weight: section == title ? .semibold : .regular))
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 11)
                .foregroundStyle(section == title ? pilotBlue : Color.primary)
                .background(section == title ? pilotBlue.opacity(0.10) : .clear, in: RoundedRectangle(cornerRadius: 9))
        }.buttonStyle(.plain)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(model.defaultStatus, systemImage: "circle.fill")
                    .font(.system(size: 10, weight: .medium)).foregroundStyle(.secondary)
                Spacer()
                Button(model.isSettingDefault ? "Aguardando macOS…" : "Definir como padrão", action: model.makeDefault).controlSize(.small)
                    .disabled(model.isSettingDefault)
                    .help("Solicita ao macOS que encaminhe links HTTP e HTTPS para o LinkPilot.")
            }
            Text(section == "Rotas" ? "Cada link, no lugar certo." : section == "Perfis" ? "Seus perfis. Suas escolhas." : "Uma rotina mais simples.")
                .font(.system(size: 28, weight: .bold, design: .rounded)).tracking(-0.7)
            Text(section == "Rotas" ? "Escolha uma vez. Deixe as regras cuidarem do resto." : section == "Perfis" ? "Perfis encontrados na instalação principal do Google Chrome." : "O LinkPilot recebe o endereço e abre o perfil que você escolher.")
                .font(.system(size: 12)).foregroundStyle(.secondary)
        }.padding(28)
    }

    private var routes: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Label("QUANDO NENHUMA REGRA COMBINAR", systemImage: "arrow.turn.down.right")
                    .font(.system(size: 10, weight: .semibold)).tracking(0.8).foregroundStyle(.secondary)
                Picker("Abrir com", selection: Binding(get: { model.configuration.fallbackProfileID ?? "" }, set: model.setFallback)) {
                    Text("Perguntar qual perfil usar").tag("")
                    ForEach(model.profiles) { Text($0.name).tag($0.id) }
                    if let id = model.configuration.fallbackProfileID, !model.profiles.contains(where: { $0.id == id }) {
                        Text("Perfil indisponível · perguntar").tag(id)
                    }
                }.disabled(model.saveBlocked).labelsHidden().frame(maxWidth: 310)
                Text("Na dúvida, perguntar é o padrão. Um perfil removido também abre o seletor.")
                    .font(.caption).foregroundStyle(.secondary)
            }.card()

            HStack {
                Text("Regras de abertura").font(.system(size: 16, weight: .semibold))
                Text("\(model.configuration.rules.count)").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button {
                    editingRule = RoutingRule(name: "", host: "")
                } label: { Label("Nova regra", systemImage: "plus") }
                    .buttonStyle(.borderedProminent).disabled(model.saveBlocked)
            }
            if model.configuration.rules.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "arrow.triangle.branch").font(.system(size: 32, weight: .light)).foregroundStyle(pilotBlue)
                    Text("Um endereço, um perfil.").font(.system(size: 16, weight: .semibold))
                    Text("Por exemplo: github.com → seu perfil de trabalho.\nPara contas no mesmo site, use “Perguntar ao abrir”.")
                        .font(.system(size: 12)).foregroundStyle(.secondary).multilineTextAlignment(.center).lineSpacing(4)
                    Button("Criar primeira regra") { editingRule = RoutingRule(name: "GitHub", host: "github.com") }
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
                Text("A primeira regra que combinar vence. Use as setas para ajustar a prioridade.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 10) {
                Label("SIMULE UM ENDEREÇO", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                    .font(.system(size: 10, weight: .semibold)).tracking(0.8).foregroundStyle(.secondary)
                HStack {
                    TextField("https://github.com", text: $model.testURL)
                        .textFieldStyle(.roundedBorder)
                    Button("Abrir link", action: model.openTest).disabled((try? WebLink.parse(model.testURL)) == nil)
                }
                if !model.testURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    routePreview
                }
                Text("A simulação usa as regras atuais. Clique em “Abrir link” para abrir o endereço no Chrome.")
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
            Toggle("Ativar \(rule.name)", isOn: Binding(get: { rule.enabled }, set: { model.toggleRule(rule.id, enabled: $0) }))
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
                    .disabled(index == 0 || model.saveBlocked).help("Aumentar prioridade")
                Button { model.moveRule(rule.id, offset: 1) } label: { Image(systemName: "chevron.down") }
                    .disabled(index == model.configuration.rules.count - 1 || model.saveBlocked).help("Diminuir prioridade")
            }.font(.system(size: 8)).buttonStyle(.plain)
            Menu {
                Button("Editar regra") { editingRule = rule }
                Button("Excluir regra", role: .destructive) { model.deleteRule(rule.id) }
            } label: { Image(systemName: "ellipsis") }.menuStyle(.borderlessButton).frame(width: 20).disabled(model.saveBlocked)
        }.padding(15)
    }

    private var profiles: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("\(model.profiles.count) perfis disponíveis").font(.headline)
                Spacer()
                Button { model.refreshProfiles() } label: { Label("Atualizar", systemImage: "arrow.clockwise") }
            }
            if let message = model.profileMessage {
                VStack(alignment: .leading, spacing: 14) {
                    Text(message).font(.callout).foregroundStyle(.secondary)
                    Button("Selecionar pasta do Chrome…", action: model.selectChromeDirectory)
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
                    Button("Copiar identificador") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(profile.id, forType: .string)
                    }.controlSize(.small)
                }.card()
            }
            Text("Os identificadores servem para abertura pelo terminal. O LinkPilot lê somente os nomes e identificadores; não lê senhas, cookies ou histórico.")
                .font(.caption).foregroundStyle(.secondary).lineSpacing(4)
        }
    }

    private var guide: some View {
        VStack(alignment: .leading, spacing: 18) {
            guideCard("01", title: "Simule antes de abrir", text: "Crie uma regra na aba Rotas e digite um endereço no simulador para conferir o destino e a regra aplicada. Clique em “Abrir link” para abrir de verdade. Quando o seletor aparecer, atalhos de 1 a 9 selecionam os perfis.")
            guideCard("02", title: "Encaminhe os links externos", text: "Clique em “Definir como padrão” e confirme no macOS. Links de aplicativos e comandos que usam o navegador padrão passarão pelo LinkPilot.")
            guideCard("03", title: "Escolha um perfil pelo terminal", text: "Use o script scripts/linkpilot do projeto. Exemplo:\nlinkpilot --profile 'Profile 1' 'https://github.com'\nO identificador correto está na aba Perfis.")
            guideCard("04", title: "Saiba onde a separação termina", text: "Links clicados dentro do Chrome continuam nele; esta versão não intercepta cliques internos. Perfis separam sessões, mas não isolam um malware instalado no computador.")
            guideCard("05", title: "Se quiser desativar", text: "Escolha Chrome ou Safari como navegador padrão nos Ajustes do Sistema → Mesa e Dock. O app não altera seus perfis nem inicia com o sistema.")
            Button("Mostrar pasta de configuração", action: model.revealConfiguration)
        }
    }

    private func guideCard(_ number: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Text(number).font(.system(size: 13, weight: .bold, design: .monospaced)).foregroundStyle(pilotBlue).padding(.top, 2)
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
        Text(String(name.prefix(1)).uppercased())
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
                Text(rule.host.isEmpty ? "Nova rota" : "Configurar rota").font(.system(size: 24, weight: .bold, design: .rounded))
                Text("Defina o endereço e o perfil que vai recebê-lo.").foregroundStyle(.secondary).font(.callout)
            }
            Form {
                TextField("Nome", text: $rule.name, prompt: Text("GitHub de trabalho"))
                TextField("Domínio", text: $rule.host, prompt: Text("github.com"))
                Toggle("Incluir subdomínios", isOn: $rule.includeSubdomains)
                TextField("Caminho opcional", text: $rule.pathPrefix, prompt: Text("/minha-organizacao"))
                Picker("Abrir com", selection: Binding(get: { rule.profileID ?? "" }, set: { rule.profileID = $0.isEmpty ? nil : $0 })) {
                    Text("Perguntar ao abrir").tag("")
                    ForEach(profiles) { Text($0.name).tag($0.id) }
                    if let id = rule.profileID, !profiles.contains(where: { $0.id == id }) {
                        Text("Indisponível: \(id)").tag(id)
                    }
                }
                Toggle("Regra ativada", isOn: $rule.enabled)
            }.formStyle(.grouped).frame(height: 300)
            if let error = validationError { Label(error, systemImage: "exclamationmark.circle").font(.caption).foregroundStyle(.red) }
            Text("O domínio é comparado por inteiro. github.com não combina com github.com.outro-site.com. Caminhos respeitam os segmentos: /work não combina com /work-extra.")
                .font(.caption).foregroundStyle(.secondary).lineSpacing(3)
            HStack {
                Button("Cancelar") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button("Salvar regra") {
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
                Label("LINKPILOT", systemImage: "arrow.triangle.branch")
                    .font(.system(size: 10, weight: .bold)).tracking(1).foregroundStyle(pilotBlue)
                Spacer()
                if model.pending.count > 1 { Text("\(model.pending.count) links na fila").font(.caption).foregroundStyle(.secondary) }
            }
            if let item = model.pending.first {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Onde vamos abrir?").font(.system(size: 26, weight: .bold, design: .rounded))
                    Text(item.url.host ?? "Link").font(.system(size: 15, weight: .semibold)).textSelection(.enabled)
                    Text(item.url.path.isEmpty ? "/" : item.url.path)
                        .font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary).lineLimit(2)
                    if item.url.scheme == "http" { Label("Conexão HTTP sem criptografia", systemImage: "lock.open").font(.caption).foregroundStyle(.orange) }
                }
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(Array(model.profiles.enumerated()), id: \.element.id) { index, profile in
                            profileButton(profile, index: index)
                        }
                        if model.profiles.isEmpty {
                            Text(model.profileMessage ?? "Nenhum perfil disponível.").font(.callout).foregroundStyle(.secondary)
                            Button("Selecionar pasta do Chrome…", action: model.selectChromeDirectory)
                        }
                    }
                }.frame(maxHeight: 240)
                Toggle("Sempre usar este perfil para este domínio", isOn: $remember)
                    .font(.caption).disabled(model.saveBlocked || (try? WebLink.validateHost(item.url.host ?? "")) == nil)
                HStack {
                    Text("\(model.isOpening ? "Abrindo…" : "Consultas e códigos do link não são exibidos nem salvos.")")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                    Spacer()
                    Button("Cancelar") { cancel() }.keyboardShortcut(.cancelAction).disabled(model.isOpening)
                }
            } else { Text("Nenhum link aguardando.") }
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
                if index < 9 { Text("\(index + 1)").font(.caption.monospaced()).foregroundStyle(.secondary) }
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
