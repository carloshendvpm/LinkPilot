# LinkPilot

[Site](https://carloshendvpm.github.io/LinkPilot/pt) | [Read in English](README.md)

Seletor local de perfis do Chrome para macOS. Recebe links externos, aplica regras por domínio e caminho e abre o perfil escolhido. Sem regra, mostra um seletor. O app é nativo, feito com SwiftUI e AppKit, sem dependências de terceiros, e a interface segue o idioma do sistema (inglês ou português do Brasil).

## Instalar

1. Baixe `LinkPilot-<versão>.zip` da [versão mais recente](https://github.com/carloshendvpm/LinkPilot/releases/latest), descompacte e mova `LinkPilot.app` para `/Applications`.
2. A versão publicada é assinada ad hoc, sem notarização da Apple, e o macOS bloqueia a primeira abertura. Em **Ajustes do Sistema → Privacidade e Segurança**, clique em **Abrir Mesmo Assim**, ou rode `xattr -dr com.apple.quarantine /Applications/LinkPilot.app`. Cada versão traz o SHA-256 do zip para conferência com `shasum -a 256`.
3. Na aba **Perfis**, confira os perfis existentes. Se o macOS bloquear a leitura, use **Selecionar pasta do Chrome…** e selecione `~/Library/Application Support/Google/Chrome`. O app lembra essa autorização por um bookmark de leitura, sem pedir acesso total ao disco. O identificador (`Default`, `Profile 1` etc.) é diferente do nome visível.
4. Na aba **Rotas**, crie uma regra. Exemplo: `github.com` → perfil de trabalho.
5. Use o campo **Simule um endereço** para conferir o perfil de destino e a regra aplicada enquanto digita. A simulação não abre o navegador. Clique em **Abrir link** para abrir de verdade. Sem regra ou destino padrão, escolha um perfil na janela; teclas de 1 a 9 também selecionam os perfis.
6. Só depois, use **Definir como padrão**. O macOS pode solicitar confirmação para HTTP e HTTPS. Enquanto processa, o botão mostra **Aguardando macOS…**. A confirmação final é **Ativo como navegador padrão**.

O app fica na barra de menus. Fechar a janela não encerra o roteador. O menu oferece **Abrir link copiado…**; a área de transferência só é lida quando você solicita essa ação.

## Regras

- A primeira regra habilitada que combinar vence; as setas ajustam a prioridade.
- Um domínio combina por inteiro: `github.com` não combina com `notgithub.com` ou `github.com.evil.example`.
- **Incluir subdomínios** é opcional e respeita os limites dos nomes.
- O domínio `localhost` combina com qualquer porta; crie uma regra separada para `127.0.0.1`.
- O caminho é opcional e respeita segmentos: `/minha-org` combina com `/minha-org/repo`, mas não com `/minha-org-extra`.
- Para Gmail ou outro site usado em duas contas, crie uma regra **Perguntar ao abrir**. O domínio sozinho não revela qual conta você pretendia usar.
- Um perfil indisponível abre o seletor, sem escolher outra conta silenciosamente.
- **Sempre usar este perfil para este domínio** cria uma regra exata no topo da lista. Não inclui subdomínios.
- Regras com nomes de domínio internacionais devem usar a representação ASCII/punycode. Regras para IPv6 ainda não estão disponíveis; os links podem ser abertos pelo seletor.

## Terminal

O script precisa de Python 3. Não é necessário torná-lo um alias nem mudar o navegador padrão para usar a abertura explícita:

```sh
./scripts/linkpilot --ask 'https://example.com'
./scripts/linkpilot --profile 'Profile 1' 'https://github.com'
./scripts/linkpilot 'http://localhost:5173'
```

Troque `Profile 1` pelo identificador mostrado na aba **Perfis**. O último exemplo segue as regras e o destino padrão. Use `--app /caminho/LinkPilot.app` para escolher outra cópia do aplicativo.

O script passa argumentos diretamente ao sistema, sem executar uma string em um shell. O protocolo é `linkpilot://open?url=URL_CODIFICADA&profile=Profile%201`; `ask=1` força a escolha manual. O script faz a codificação, incluindo consultas e fragmentos de links de autenticação. A abertura pode ser solicitada por outros apps; ela não altera regras automaticamente.

## Dados e segurança

- Lê somente metadados de nomes e identificadores em `~/Library/Application Support/Google/Chrome/Local State` e verifica se as pastas dos perfis existem. Não abre Cookies, Login Data, histórico ou chaves do navegador.
- Grava regras e destino padrão em `~/Library/Application Support/LinkPilot/config.json`. Diretório criado com modo `0700`; arquivo com `0600`.
- A autorização opcional da pasta Chrome é guardada como bookmark de leitura nas preferências locais do app. O app não recebe senhas de contas nem solicita acesso total ao disco.
- Não mantém histórico dos endereços abertos nem grava parâmetros de consulta. Links pendentes ficam apenas em memória e são descartados ao sair. O app não realiza requisições de rede; o navegador de destino carregará o site.
- Aceita somente destinos HTTP/HTTPS, sem usuário/senha embutidos. Não aceita `file:`, `javascript:`, comandos ou diretórios de perfis arbitrários.
- A declaração de navegador também inclui HTML/XHTML, necessária para a descoberta pelo seletor dos Ajustes. Documentos HTML locais recebidos pelo fluxo de abertura de arquivos do macOS são encaminhados diretamente ao Chrome. Esse fluxo não interpreta conteúdo e não aceita pastas, outros tipos ou arquivos remotos. O protocolo `linkpilot:` e o comando do terminal continuam rejeitando todos os destinos `file:`.
- Não modifica os dados do Chrome, não instala extensões, não inicia com o sistema e não altera o navegador padrão ao iniciar.
- Se o arquivo de configuração estiver corrompido, preserva-o, mostra um erro e bloqueia gravações; a recuperação exige corrigir o arquivo e reabrir o aplicativo.
- Perfis organizam sessões; não isolam malware executado no mesmo usuário do sistema.

## Limites desta versão

- macOS 14 ou posterior, instalação principal do Google Chrome. Perfis do Chrome Beta, Canary ou diretórios personalizados não são descobertos.
- Roteia links entregues pelo sistema. Cliques normais dentro de páginas permanecem no Chrome; esta versão não inclui extensão de interceptação.
- Ferramentas que forçam um navegador específico podem ignorar o navegador padrão. Use o script explícito nesses casos.
- Não depende da identificação do aplicativo de origem, que é pouco confiável para links abertos pelo terminal.
- A versão publicada é assinada ad hoc, sem notarização; veja **Instalar**.
- O teste final de login em serviços reais e ativação como padrão deve ser feito pelo usuário. Não use links de autenticação reais para depurar ou registrar capturas.

## Compilar e verificar

Requer Command Line Tools da Apple com Swift 6 ou posterior. Não baixa dependências.

```sh
./scripts/test.sh
./scripts/build.sh
LINKPILOT_ARCHS=arm64 ./scripts/build.sh   # mais rápido, só uma arquitetura
```

Os testes executam cenários de roteamento e segurança usando Foundation, sem depender de XCTest ou Xcode completo, além de testes do script Python e da conferência das traduções: `scripts/check-localization.py` compila o app extraindo as strings e falha se faltar tradução, sobrar chave ou os especificadores de formato divergirem. O build cria `dist/LinkPilot.app` universal (Apple Silicon e Intel), gera o ícone e verifica a assinatura local e o contrato do pacote com `scripts/check-bundle.py`. Após instalar e ativar, `swift scripts/check-default.swift /Applications/LinkPilot.app` confere os destinos reais de HTTP e HTTPS via Launch Services.

Para publicar uma versão, atualize `CFBundleShortVersionString` e `CFBundleVersion` em `Resources/Info.plist`, registre a mudança no [CHANGELOG.md](CHANGELOG.md) e envie a tag correspondente (`git tag v1.0.0 && git push origin v1.0.0`). O workflow de release testa, compila e publica o zip com o checksum.

## Estrutura

- `Sources/LinkPilotCore`: validação de links, regras, seleção de destino, descoberta dos perfis e persistência.
- `Sources/LinkPilot`: janelas, menu, integração com Launch Services e abertura do Chrome.
- `Tests/LinkPilotCoreTests`: cenários executáveis do núcleo.
- `scripts/linkpilot`: abertura de links pelo terminal.
- `Resources/Info.plist`: declaração dos protocolos HTTP, HTTPS e LinkPilot.
- `Resources/pt-BR.lproj`: traduções da interface. O inglês é o idioma base do código.

## Desativar

Em **Ajustes do Sistema → Mesa e Dock → Navegador padrão**, escolha seu navegador anterior. Encerre o LinkPilot pelo menu e remova o app se desejar. Isso não apaga os perfis do Chrome. A configuração pode ser guardada para reinstalação ou removida separadamente.

## Licença

[MIT](LICENSE) © 2026 Carlos Henrique
