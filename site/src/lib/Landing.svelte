<script lang="ts">
  import { asset, resolve } from '$app/paths';
  import Board from './Board.svelte';
  import Copy from './Copy.svelte';
  import Mark from './Mark.svelte';
  import Picker from './Picker.svelte';
  import Simulator from './Simulator.svelte';
  import { DOWNLOAD, REPO, SITE, type Content } from './content.ts';
  import { Routes } from './routes.svelte.ts';

  let { c }: { c: Content } = $props();
  // svelte-ignore state_referenced_locally
  const routes = new Routes(c.rules);
  const pt = $derived(c.lang === 'pt');
  const here = $derived(pt ? `${SITE}/pt` : `${SITE}/`);
</script>

<svelte:head>
  <title>{c.title}</title>
  <meta name="description" content={c.description} />
  <link rel="canonical" href={here} />
  <link rel="alternate" hreflang="en" href="{SITE}/" />
  <link rel="alternate" hreflang="pt-BR" href="{SITE}/pt" />
  <link rel="alternate" hreflang="x-default" href="{SITE}/" />
  <meta property="og:type" content="website" />
  <meta property="og:title" content={c.title} />
  <meta property="og:description" content={c.description} />
  <meta property="og:url" content={here} />
  <meta property="og:image" content="{SITE}/share-{c.lang}.jpg" />
  <meta property="og:image:width" content="1200" />
  <meta property="og:image:height" content="630" />
  <meta name="twitter:card" content="summary_large_image" />
</svelte:head>

<a class="skip" href="#main">{c.skip}</a>

<div class="hero">
  <header class="wrap">
    <a class="logo" href={pt ? resolve('/pt') : resolve('/')}><Mark />LinkPilot</a>
    <nav>
      <a class="wide" href="#rules">{c.nav.rules}</a>
      <a class="wide" href="#privacy">{c.nav.privacy}</a>
      <a class="wide" href="#install">{c.nav.install}</a>
      <a href={REPO}>{c.nav.code}</a>
      <a href={pt ? resolve('/') : resolve('/pt')} hreflang={c.other.lang} lang={c.other.lang}>{c.other.label}</a>
    </nav>
  </header>

  <main id="main" class="wrap" tabindex="-1">
    <h1>{c.hero.h1}</h1>
    <div class="lead">
      <p>{c.hero.p}</p>
      <div><a class="btn" href={DOWNLOAD}>{c.hero.get}</a><p class="note">{c.hero.note}</p></div>
    </div>
    <Board {c} {routes} />
  </main>
</div>

<section id="rules">
  <div class="wrap two">
    <div class="say"><h2>{c.sim.h2}</h2><p>{c.sim.p}</p></div>
    <Simulator {c} {routes} />
  </div>
</section>

<section class="sky">
  <div class="wrap two flip">
    <Picker {c} {routes} />
    <div class="say"><h2>{c.pick.h2}</h2><p>{c.pick.p}</p></div>
  </div>
</section>

<section>
  <div class="wrap">
    <div class="app">
      <div class="say"><h2>{c.mac.h2}</h2>{#each c.mac.p as p}<p>{p}</p>{/each}</div>
      <img src={asset(pt ? 'telas/linkpilot-regras-pt.webp' : 'telas/linkpilot-regras-en.webp')} alt={c.mac.alt} width="1860" height="1536" loading="lazy" />
    </div>
    <div class="term">
      <div><h3>{c.mac.h3}</h3><p>{c.mac.term}</p></div>
      <div class="cmd"><code>{c.mac.cmd}</code><Copy text={c.mac.cmd} label={c.mac.copy} done={c.mac.copied} /></div>
    </div>
  </div>
</section>

<section id="privacy" class="navy">
  <div class="wrap">
    <div class="say"><h2>{c.priv.h2}</h2><p>{c.priv.p} <a href={REPO}>{c.priv.code}</a></p></div>
    <div class="facts">
      {#each [[c.priv.reads, c.priv.readsList], [c.priv.keeps, c.priv.keepsList], [c.priv.never, c.priv.neverList]] as [t, list]}
        <div><h3>{t}</h3><ul>{#each list as x}<li>{x}</li>{/each}</ul></div>
      {/each}
    </div>
  </div>
</section>

<section id="install">
  <div class="wrap">
    <h2>{c.inst.h2}</h2>
    <ol class="steps">{#each c.inst.steps as s}<li><h3>{s.t}</h3><p>{s.d}</p></li>{/each}</ol>
    <p class="get"><a class="btn dark" href={DOWNLOAD}>{c.hero.get}</a><a href="{DOWNLOAD}.sha256">{c.inst.sum}</a></p>
  </div>
</section>

<section class="sky">
  <div class="wrap two faq">
    <h2>{c.faq.h2}</h2>
    <div>{#each c.faq.items as i}<details><summary>{i.q}</summary><p>{i.a}</p></details>{/each}</div>
  </div>
</section>

<footer>
  <div class="wrap">
    <h2>{c.end.h2}</h2>
    <a class="btn" href={DOWNLOAD}>{c.hero.get}</a>
    <p class="fine">
      <span>{c.end.by} <a href="https://carloshendvpm.github.io/up_portfolio/{pt ? '' : 'en'}">Carlos Henrique</a></span>
      <a href="{REPO}/blob/main/LICENSE">{c.end.license}</a>
      <a href={REPO}>GitHub</a>
    </p>
  </div>
  <div class="big"><Mark /></div>
</footer>

<style>
  .wrap { width: min(78rem, 100% - 2 * var(--edge)); margin-inline: auto; }
  .hero { background: var(--mint); }
  header { display: flex; align-items: center; justify-content: space-between; gap: 1rem; padding-block: 1.3rem; }
  .logo { display: flex; align-items: center; gap: 0.55rem; font: 800 1.45rem/1 var(--display); letter-spacing: -0.02em; text-decoration: none; }
  .logo :global(svg) { width: 1.35rem; }
  nav { display: flex; gap: clamp(1rem, 2.4vw, 2rem); font-weight: 550; }
  nav a { text-decoration: none; }
  nav a:hover { text-decoration: underline; }
  main { padding-block: clamp(1.6rem, 2.6vw, 2.4rem) clamp(3rem, 5vw, 4.5rem); outline: none; }
  h1 { max-width: 25ch; font: 800 clamp(2.9rem, 6.9vw, 6.1rem)/0.98 var(--display); letter-spacing: -0.035em; }
  .lead { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 1.5rem 4rem; align-items: start; margin: 1.5rem 0 clamp(2rem, 3vw, 2.6rem); }
  .lead > p { max-width: 38rem; font-size: 1.25rem; }
  .note { max-width: 21rem; margin-top: 0.7rem; font-size: 0.98rem; }
  section { padding-block: clamp(4.5rem, 10vw, 8.5rem); }
  .sky { background: var(--sky); }
  .navy { background: var(--navy); color: #fff; }
  .two { display: grid; grid-template-columns: minmax(0, 0.85fr) minmax(0, 1fr); gap: clamp(2.2rem, 7vw, 7rem); align-items: start; }
  .flip { grid-template-columns: minmax(0, 1fr) minmax(0, 0.9fr); align-items: center; }
  h2 { max-width: 14ch; font: 800 clamp(2.2rem, 5vw, 4rem)/1.02 var(--display); letter-spacing: -0.028em; }
  .say p { max-width: 34rem; margin-top: 1.2rem; font-size: 1.15rem; }
  .app { display: grid; grid-template-columns: minmax(0, 0.7fr) minmax(0, 1fr); gap: clamp(2rem, 6vw, 6rem); align-items: center; }
  .app img { display: block; width: 100%; height: auto; border-radius: 0.9rem; box-shadow: 0 0 0 1px rgb(20 32 74 / 0.12), 0 2.5rem 5rem -1.5rem rgb(20 32 74 / 0.4); }
  .term { display: grid; grid-template-columns: minmax(0, 0.7fr) minmax(0, 1fr); gap: 1.5rem clamp(2rem, 6vw, 6rem); align-items: center; margin-top: clamp(3.5rem, 8vw, 6.5rem); }
  h3 { font: 750 1.5rem/1.15 var(--display); letter-spacing: -0.01em; }
  .term p { margin-top: 0.6rem; }
  .cmd { display: flex; align-items: center; justify-content: space-between; gap: 1rem; padding: 1.1rem 1.2rem 1.1rem 1.5rem; border-radius: 0.9rem; background: var(--navy); color: var(--mint); }
  .cmd code { min-width: 0; font: 1rem/1.5 var(--mono); overflow-wrap: anywhere; }
  .cmd :global(.copy) { flex: none; padding: 0.45rem 1rem 0.52rem; border: 0; border-radius: 2rem; background: #fff; color: var(--navy); font: 600 0.95rem/1.3 var(--body); cursor: pointer; }
  .cmd :global(.copy:hover) { background: var(--mint); }
  .navy .say p { max-width: 42rem; }
  .facts { display: grid; grid-template-columns: 1.3fr 1fr 1fr; gap: 2.2rem clamp(2rem, 5vw, 5rem); margin-top: clamp(2.5rem, 6vw, 4.5rem); }
  .facts ul { margin: 0.9rem 0 0; padding: 0; list-style: none; font-size: 1.12rem; }
  .facts li + li { margin-top: 0.5rem; }
  .facts h3 { color: var(--mint); }
  .steps { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 2.4rem 2rem; margin: clamp(2.5rem, 6vw, 4.5rem) 0 0; padding: 0; list-style: none; counter-reset: s; }
  .steps li { position: relative; padding-top: 3.9rem; counter-increment: s; }
  .steps li::before { content: counter(s); position: absolute; z-index: 1; left: 0; top: 0; display: grid; place-items: center; width: 2.7rem; height: 2.7rem; border-radius: 50%; background: var(--navy); color: #fff; font: 750 1.25rem/1 var(--display); }
  .steps li:not(:last-child)::after { content: ''; position: absolute; left: 1.3rem; right: -2.3rem; top: 1.05rem; height: 0.6rem; background: var(--mint); }
  .steps p { margin-top: 0.5rem; }
  .get { display: flex; flex-wrap: wrap; align-items: center; gap: 1rem 1.8rem; margin-top: 3rem; }
  details { border-top: 2px solid var(--navy); }
  details:last-child { border-bottom: 2px solid var(--navy); }
  summary { display: flex; justify-content: space-between; gap: 1.5rem; padding: 1.1rem 0; font-size: 1.15rem; font-weight: 650; list-style: none; cursor: pointer; }
  summary::-webkit-details-marker { display: none; }
  summary::after { content: ''; flex: none; width: 0.65rem; height: 0.65rem; margin: 0.35rem 0.3rem 0 0; border: solid currentColor; border-width: 0 2.5px 2.5px 0; transform: rotate(45deg); transition: transform 0.2s; }
  details[open] summary::after { transform: translateY(0.3rem) rotate(225deg); }
  details p { max-width: 38rem; padding-bottom: 1.3rem; }
  footer { position: relative; overflow: hidden; padding-block: clamp(4.5rem, 10vw, 8.5rem) 2rem; background: var(--mint); }
  footer .wrap { position: relative; z-index: 1; }
  footer h2 { margin-bottom: 1.8rem; font-size: clamp(2.6rem, 7vw, 5.6rem); }
  .fine { display: flex; flex-wrap: wrap; gap: 0.6rem 1.8rem; margin-top: clamp(4rem, 10vw, 8rem); }
  .big { position: absolute; right: -2rem; bottom: -9rem; width: min(38rem, 55vw); color: #86d6c9; }
  .big :global(svg) { display: block; }

  @media (max-width: 60rem) {
    .two, .flip, .app, .term, .lead, .facts { grid-template-columns: minmax(0, 1fr); }
    .flip .say { order: -1; }
    .steps { grid-template-columns: minmax(0, 1fr); gap: 0; }
    .steps li { padding: 0 0 2rem 4rem; }
    .steps li:not(:last-child)::after { left: 1.05rem; right: auto; top: 1.3rem; bottom: -1rem; width: 0.6rem; height: auto; }
  }
  @media (max-width: 40rem) {
    .wide { display: none; }
    .cmd { flex-direction: column; align-items: flex-start; }
  }
</style>
