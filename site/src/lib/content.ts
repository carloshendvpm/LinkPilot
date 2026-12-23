import type { ProfileId, Rule } from './router.ts';

export const VERSION = '1.0.0';
export const SITE = 'https://carloshendvpm.github.io/LinkPilot';
export const REPO = 'https://github.com/carloshendvpm/LinkPilot';
export const DOWNLOAD = `${REPO}/releases/download/v${VERSION}/LinkPilot-${VERSION}.zip`;
export const HOSTS = ['docs.google.com', 'notion.so', 'linkedin.com'];

const rules = (n: string[]): Rule[] => [
  { id: 1, name: n[0], host: 'github.com', path: '/acme', sub: false, to: 'work', on: true },
  { id: 2, name: n[1], host: 'github.com', path: '', sub: false, to: 'home', on: true },
  { id: 3, name: 'YouTube', host: 'youtube.com', path: '', sub: true, to: 'home', on: true },
  { id: 4, name: 'Figma', host: 'figma.com', path: '', sub: true, to: 'work', on: true },
  { id: 5, name: 'Google Docs', host: 'docs.google.com', path: '', sub: false, to: null, on: true }
];

const en = {
  lang: 'en' as 'en' | 'pt',
  title: 'LinkPilot: every link in the right Chrome profile',
  description: 'A free, open-source Mac app that opens each link you click in the right Chrome profile. Work links in work, personal links in personal. When no rule matches, it asks.',
  other: { label: 'Português', lang: 'pt-BR' },
  skip: 'Skip to content',
  nav: { rules: 'Rules', privacy: 'Privacy', install: 'Install', code: 'Source code' },
  profiles: { work: 'Work', home: 'Personal', study: 'Studies' } as Record<ProfileId, string>,
  rules: rules(['Company GitHub', 'Personal GitHub']),
  hero: {
    h1: 'Every link opens in the right Chrome profile.',
    p: 'Set LinkPilot as your default browser. When you click a link in Slack, Mail or the terminal, it follows your rules and picks the profile for you.',
    get: 'Download for Mac',
    note: 'Free and open source. Needs macOS 14 or later and Google Chrome.',
    board: 'Click a link and see where it goes',
    links: ['github.com/acme/site', 'youtube.com/watch', 'figma.com/file', 'github.com/my-blog', 'docs.google.com/plan'],
    ask: 'Where should this open?',
    idle: 'Asks when it isn’t sure',
    empty: 'No links yet',
    went: (link: string, p: string) => `${link} opened in ${p}`,
    asks: (link: string) => `${link}: LinkPilot asks where to open`
  },
  sim: {
    h2: 'The first rule that matches wins',
    p: 'A rule can cover a whole site or just one path. Try an address, then move Personal GitHub to the top: the company link ends up in the wrong place. Order matters.',
    field: 'Address to test',
    tries: ['https://github.com/acme/site', 'https://github.com/my-blog', 'https://notgithub.com', 'https://music.youtube.com'],
    opens: (p: string) => `Opens in ${p}`,
    asks: 'Asks which profile to use',
    because: (r: string) => `Rule: ${r}`,
    none: 'No rule matched.',
    bad: 'Use a full address',
    badWhy: 'It has to start with http:// or https://, with no username or password.',
    ask: 'Ask',
    on: (r: string) => `Turn on ${r}`,
    up: (r: string) => `Move ${r} up`,
    down: (r: string) => `Move ${r} down`,
    list: 'Rules, in order of priority'
  },
  pick: {
    h2: 'When in doubt, it asks',
    p: 'Some sites belong to both sides of your life. LinkPilot never guesses: it shows your profiles and you press a number. If the answer is always the same, tick the box and it becomes a rule.',
    title: 'Where should this open?',
    always: 'Always use this profile for this domain',
    hint: 'Press 1, 2 or 3, or click a profile.',
    done: (host: string, p: string) => `${host} opened in ${p}.`,
    ruled: (host: string, p: string) => `From now on, ${host} always opens in ${p}. The new rule is at the top of the list above.`,
    again: 'Send another link'
  },
  mac: {
    h2: 'A small app that stays out of the way',
    p: ['It’s native, takes up less than 1 MB to download and lives in the menu bar. Close the window and your rules keep working.', 'You see every rule in one place and can test an address before anything opens.'],
    alt: 'LinkPilot window with five rules: company GitHub and Figma open in Work, personal GitHub and YouTube in Personal, and Google Docs asks.',
    h3: 'It works from the terminal too',
    term: 'Choose the profile yourself, or let the rules decide. The script is in the repository and needs Python 3.',
    cmd: "./scripts/linkpilot --profile 'Profile 1' https://github.com",
    copy: 'Copy command',
    copied: 'Copied'
  },
  priv: {
    h2: 'It never leaves your Mac',
    p: 'LinkPilot makes no network requests. There’s no account, no server and no history of what you open.',
    reads: 'What it reads',
    readsList: ['The names of your Chrome profiles', 'The address of the link you clicked, only while it’s being opened'],
    never: 'What it never opens',
    neverList: ['Passwords', 'Cookies', 'Browsing history'],
    keeps: 'What it saves',
    keepsList: ['Your rules, in one file on your Mac'],
    code: 'Read the code'
  },
  inst: {
    h2: 'Ready in four steps',
    steps: [
      { t: 'Download and move', d: 'Unzip the file and drag LinkPilot to your Applications folder.' },
      { t: 'Allow it once', d: 'Apple hasn’t notarized this version, so macOS blocks the first launch. In System Settings, open Privacy & Security and click Open Anyway.' },
      { t: 'Create your first rule', d: 'Pick a site and a profile, and check it in the simulator.' },
      { t: 'Set as default', d: 'Click Set as Default and confirm in macOS. From then on, your links go through LinkPilot.' }
    ],
    sum: 'Check the file’s SHA-256'
  },
  faq: {
    h2: 'Good to know first',
    items: [
      { q: 'Does it work with links I click inside Chrome?', a: 'No. Those stay in the profile you’re in. LinkPilot handles links that come from other apps.' },
      { q: 'Does it support other browsers?', a: 'Not yet. It works with the main Google Chrome app, not with Beta, Canary, Safari, Arc or Edge.' },
      { q: 'I use two Gmail accounts. Can it tell them apart?', a: 'The address alone doesn’t say which account you meant. For sites like that, create a rule that asks when opening.' },
      { q: 'What if I delete a profile that has a rule?', a: 'LinkPilot asks where to open. It never picks another account on its own.' },
      { q: 'How do I stop using it?', a: 'Choose another default browser in System Settings, under Desktop & Dock, quit LinkPilot and delete the app.' }
    ]
  },
  end: { h2: 'One link. One destination.', by: 'Made by', license: 'MIT License' }
};

export type Content = typeof en;

const pt: Content = {
  lang: 'pt',
  title: 'LinkPilot: cada link no perfil certo do Chrome',
  description: 'Um app gratuito e de código aberto para Mac que abre cada link no perfil certo do Chrome. Trabalho no de trabalho, o resto no pessoal. Sem regra, ele pergunta.',
  other: { label: 'English', lang: 'en' },
  skip: 'Ir para o conteúdo',
  nav: { rules: 'Regras', privacy: 'Privacidade', install: 'Instalar', code: 'Código' },
  profiles: { work: 'Trabalho', home: 'Pessoal', study: 'Estudos' },
  rules: rules(['GitHub da empresa', 'GitHub pessoal']),
  hero: {
    h1: 'Cada link abre no perfil certo do Chrome.',
    p: 'Defina o LinkPilot como navegador padrão. Quando você clica num link no Slack, no Mail ou no terminal, ele segue as suas regras e escolhe o perfil por você.',
    get: 'Baixar para Mac',
    note: 'Gratuito e de código aberto. Precisa do macOS 14 ou mais novo e do Google Chrome.',
    board: 'Clique num link e veja para onde ele vai',
    links: ['github.com/acme/site', 'youtube.com/watch', 'figma.com/file', 'github.com/meu-blog', 'docs.google.com/plano'],
    ask: 'Onde vamos abrir?',
    idle: 'Pergunta quando não tem certeza',
    empty: 'Nenhum link ainda',
    went: (link, p) => `${link} abriu em ${p}`,
    asks: (link) => `${link}: o LinkPilot pergunta onde abrir`
  },
  sim: {
    h2: 'A primeira regra que combinar vence',
    p: 'Uma regra pode valer para o site inteiro ou só para um caminho. Teste um endereço e depois leve GitHub pessoal para o topo: o link da empresa vai parar no lugar errado. A ordem importa.',
    field: 'Endereço para testar',
    tries: ['https://github.com/acme/site', 'https://github.com/meu-blog', 'https://notgithub.com', 'https://music.youtube.com'],
    opens: (p) => `Abre em ${p}`,
    asks: 'Pergunta qual perfil usar',
    because: (r) => `Regra: ${r}`,
    none: 'Nenhuma regra combinou.',
    bad: 'Use um endereço completo',
    badWhy: 'Ele precisa começar com http:// ou https://, sem usuário nem senha.',
    ask: 'Perguntar',
    on: (r) => `Ligar ${r}`,
    up: (r) => `Subir ${r}`,
    down: (r) => `Descer ${r}`,
    list: 'Regras, em ordem de prioridade'
  },
  pick: {
    h2: 'Na dúvida, ele pergunta',
    p: 'Alguns sites servem para os dois lados da sua vida. O LinkPilot não adivinha: mostra os seus perfis e você aperta um número. Se a resposta é sempre a mesma, marque a caixa e ela vira regra.',
    title: 'Onde vamos abrir?',
    always: 'Sempre usar este perfil para este domínio',
    hint: 'Aperte 1, 2 ou 3, ou clique num perfil.',
    done: (host, p) => `${host} abriu em ${p}.`,
    ruled: (host, p) => `Agora ${host} abre sempre em ${p}. A regra nova está no topo da lista acima.`,
    again: 'Mandar outro link'
  },
  mac: {
    h2: 'Um app pequeno, que não atrapalha',
    p: ['É nativo, tem menos de 1 MB para baixar e mora na barra de menus. Feche a janela e as regras continuam valendo.', 'Todas as regras ficam num lugar só, e dá para testar um endereço antes de abrir qualquer coisa.'],
    alt: 'Janela do LinkPilot com cinco regras: GitHub da empresa e Figma abrem em Trabalho, GitHub pessoal e YouTube em Pessoal, e Google Docs pergunta.',
    h3: 'Funciona no terminal também',
    term: 'Escolha o perfil você mesmo ou deixe as regras decidirem. O script está no repositório e precisa de Python 3.',
    cmd: "./scripts/linkpilot --profile 'Profile 1' https://github.com",
    copy: 'Copiar comando',
    copied: 'Copiado'
  },
  priv: {
    h2: 'Nada sai do seu Mac',
    p: 'O LinkPilot não acessa a rede. Não tem conta, não tem servidor e não guarda histórico do que você abre.',
    reads: 'O que ele lê',
    readsList: ['Os nomes dos seus perfis do Chrome', 'O endereço do link clicado, só enquanto abre'],
    never: 'O que ele nunca abre',
    neverList: ['Senhas', 'Cookies', 'Histórico de navegação'],
    keeps: 'O que ele salva',
    keepsList: ['As suas regras, num arquivo no seu Mac'],
    code: 'Ler o código'
  },
  inst: {
    h2: 'Pronto em quatro passos',
    steps: [
      { t: 'Baixe e mova', d: 'Descompacte o arquivo e arraste o LinkPilot para a pasta Aplicativos.' },
      { t: 'Libere uma vez', d: 'Esta versão não foi notarizada pela Apple, então o macOS bloqueia a primeira abertura. Em Ajustes do Sistema, vá em Privacidade e Segurança e clique em Abrir Mesmo Assim.' },
      { t: 'Crie a primeira regra', d: 'Escolha um site e um perfil, e confira no simulador.' },
      { t: 'Defina como padrão', d: 'Clique em Definir como padrão e confirme no macOS. A partir daí, os seus links passam pelo LinkPilot.' }
    ],
    sum: 'Conferir o SHA-256 do arquivo'
  },
  faq: {
    h2: 'Bom saber antes',
    items: [
      { q: 'Funciona com links que eu clico dentro do Chrome?', a: 'Não. Esses ficam no perfil em que você está. O LinkPilot cuida dos links que vêm de outros apps.' },
      { q: 'Funciona com outros navegadores?', a: 'Ainda não. Ele trabalha com o Google Chrome principal, não com Beta, Canary, Safari, Arc ou Edge.' },
      { q: 'Uso duas contas do Gmail. Ele sabe qual é qual?', a: 'O endereço sozinho não diz qual conta você queria. Para sites assim, crie uma regra que pergunta ao abrir.' },
      { q: 'E se eu apagar um perfil que tem regra?', a: 'O LinkPilot pergunta onde abrir. Ele nunca escolhe outra conta sozinho.' },
      { q: 'Como faço para parar de usar?', a: 'Escolha outro navegador padrão em Ajustes do Sistema, na parte Mesa e Dock, encerre o LinkPilot e apague o app.' }
    ]
  },
  end: { h2: 'Um link. Um destino.', by: 'Feito por', license: 'Licença MIT' }
};

export { en, pt };
