<script lang="ts">
  import { onMount } from 'svelte';
  import Mark from './Mark.svelte';
  import type { Content } from './content.ts';
  import type { ProfileId } from './router.ts';
  import type { Routes } from './routes.svelte.ts';

  let { c, routes }: { c: Content; routes: Routes } = $props();
  type End = 'work' | 'ask' | 'home';
  type Trip = { id: number; link: string; to: End; d: string };
  const ends: End[] = ['work', 'ask', 'home'];

  let board: HTMLElement, hub: HTMLElement, source: HTMLElement;
  const wins: Partial<Record<End, HTMLElement>> = $state({});
  let lines = $state<Record<string, string>>({});
  let size = $state({ w: 0, h: 0 });
  let trips = $state<Trip[]>([]);
  let opened = $state<Record<'work' | 'home', { id: number; link: string }[]>>({ work: [], home: [] });
  let asking = $state<string | null>(null);
  let said = $state('');
  let touched = false, n = 0;
  const calm = () => matchMedia('(prefers-reduced-motion: reduce)').matches;

  /** As linhas saem da posição real das caixas, então servem lado a lado ou empilhadas. */
  function measure() {
    const o = board.getBoundingClientRect();
    const at = (el: HTMLElement) => { const r = el.getBoundingClientRect(); return { x: r.left - o.left, y: r.top - o.top, w: r.width, h: r.height }; };
    const h = at(hub), s = at(source), hx = h.x + h.w / 2, hy = h.y + h.h / 2;
    const stacked = s.y + s.h <= h.y;
    const next: Record<string, string> = { trunk: stacked ? `M${hx} ${s.y + s.h - 8}V${hy}` : `M${s.x + s.w - 8} ${hy}H${hx}` };
    for (const e of ends) {
      const w = at(wins[e]!), y = w.y + (stacked ? 30 : w.h / 2), x = w.x + 10;
      const bend = (x - hx) * 0.55;
      next[e] = stacked ? (y - hy < 30 ? `M${hx} ${hy}H${x}` : `M${hx} ${hy}V${y - 18}Q${hx} ${y} ${hx + 18} ${y}H${x}`) : `M${hx} ${hy}C${hx + bend} ${hy} ${x - bend} ${y} ${x} ${y}`;
    }
    size = { w: o.width, h: o.height };
    lines = next;
  }

  function arrive(t: { link: string; to: End }) {
    if (t.to === 'ask') { asking = t.link; said = c.hero.asks(t.link); }
    else drop(t.link, t.to);
  }
  function drop(link: string, to: 'work' | 'home') {
    opened[to] = [{ id: ++n, link }, ...opened[to].filter((x) => x.link !== link)].slice(0, 2);
    said = c.hero.went(link, c.profiles[to]);
  }
  function send(link: string, chip: HTMLElement) {
    const to = routes.decide(new URL('https://' + link)).to;
    // O quadro tem dois perfis; Estudos só existe na pergunta mais abaixo.
    const end: End = to === 'work' || to === 'home' ? to : 'ask';
    if (calm()) return arrive({ link, to: end });
    const o = board.getBoundingClientRect(), r = chip.getBoundingClientRect();
    const x = r.left - o.left + r.width / 2, y = r.top - o.top + r.height / 2;
    const [, hx, hy] = lines[end].match(/^M([\d.-]+) ([\d.-]+)/)!.map(Number);
    trips.push({ id: ++n, link, to: end, d: `M${x} ${y}L${hx} ${hy}${lines[end].replace(/^M[\d.-]+ [\d.-]+/, '')}` });
  }
  function ride(el: HTMLElement, trip: Trip) {
    el.style.offsetPath = `path("${trip.d}")`;
    const a = el.animate(
      [{ offsetDistance: '0%', opacity: 1 }, { offsetDistance: '88%', opacity: 1, offset: 0.9 }, { offsetDistance: '100%', opacity: 0 }],
      { duration: 1150, easing: 'cubic-bezier(.6,.05,.25,1)', fill: 'forwards' }
    );
    a.onfinish = () => { trips = trips.filter((t) => t.id !== trip.id); arrive(trip); };
    return () => a.cancel();
  }
  function choose(p: 'work' | 'home') { if (asking) { drop(asking, p); asking = null; } }

  onMount(() => {
    measure();
    const ro = new ResizeObserver(measure);
    ro.observe(board);
    document.fonts.ready.then(measure);
    const chips = [...source.querySelectorAll('button')];
    // Uma demonstração ao abrir; depois, quem manda é o visitante.
    const order = [0, 1, 4];
    const timers = order.map((i, k) => setTimeout(() => { if (!touched) send(c.hero.links[i], chips[i]); }, calm() ? 0 : 900 + k * 1000));
    return () => { ro.disconnect(); timers.forEach(clearTimeout); };
  });
</script>

<div class="board" bind:this={board}>
  <svg class="lines" viewBox="0 0 {size.w || 1} {size.h || 1}" aria-hidden="true">
    {#each Object.entries(lines) as [k, d] (k)}<path {d} class={k} />{/each}
  </svg>

  <div class="source">
    <p>{c.hero.board}</p>
    <div class="chips" bind:this={source}>
      {#each c.hero.links as link}
        <button onclick={(e) => { touched = true; send(link, e.currentTarget); }}>{link}</button>
      {/each}
    </div>
  </div>

  <div class="hub" bind:this={hub}><Mark tile /></div>

  <div class="ends">
    {#each ends as e (e)}
      <div class="win {e}" bind:this={wins[e]}>
        {#if e === 'ask'}
          <strong>{asking ? c.hero.ask : c.hero.idle}</strong>
          {#if asking}
            <span class="link">{asking}</span>
            <span class="two">
              <button onclick={() => choose('work')}>{c.profiles.work}</button>
              <button onclick={() => choose('home')}>{c.profiles.home}</button>
            </span>
          {/if}
        {:else}
          <strong><i></i>{c.profiles[e as ProfileId]}</strong>
          {#each opened[e] as item (item.id)}<span class="link in">{item.link}</span>{:else}<span class="none">{c.hero.empty}</span>{/each}
        {/if}
      </div>
    {/each}
  </div>

  {#each trips as t (t.id)}<span class="trip" aria-hidden="true" {@attach (el) => ride(el as HTMLElement, t)}>{t.link}</span>{/each}
  <p class="sr" aria-live="polite">{said}</p>
</div>

<style>
  .board { position: relative; display: grid; grid-template-columns: minmax(15rem, 1fr) 5.5rem minmax(17rem, 1.15fr); column-gap: clamp(2rem, 8vw, 8rem); align-items: center; }
  .lines { position: absolute; inset: 0; width: 100%; height: 100%; overflow: visible; pointer-events: none; }
  .lines path { fill: none; stroke: var(--navy); stroke-width: 14; stroke-linecap: round; stroke-linejoin: round; }
  .source, .hub, .ends { position: relative; }
  .source p { margin-bottom: 0.9rem; font-weight: 600; }
  .chips { display: flex; flex-direction: column; align-items: flex-start; gap: 0.55rem; }
  .chips button, .trip { padding: 0.55rem 1.05rem 0.6rem; border: 0; border-radius: 2rem; background: #fff; color: var(--navy); font: 600 1rem/1.25 var(--body); white-space: nowrap; }
  .chips button { cursor: pointer; transition: background 0.15s, color 0.15s; }
  .chips button:hover { background: var(--navy); color: #fff; }
  .chips button:active { transform: scale(0.97); }
  .hub { width: 5.5rem; }
  .hub :global(svg) { display: block; width: 100%; }
  .ends { display: grid; gap: 0.9rem; }
  .win { display: flex; flex-direction: column; align-items: flex-start; gap: 0.35rem; min-height: 7.6rem; padding: 0.9rem 1.2rem 1rem; border-radius: 1rem; background: #fff; }
  .win.ask { background: var(--navy); color: #fff; }
  .win strong { display: flex; align-items: center; gap: 0.55rem; font-weight: 700; }
  .win i { width: 0.8rem; height: 0.8rem; border-radius: 50%; background: var(--blue); }
  .win.home i { background: var(--orange); }
  .link { max-width: 100%; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
  .none { color: #5a6485; }
  .in { animation: land 0.35s cubic-bezier(0.2, 0, 0, 1); }
  @keyframes land { from { opacity: 0; transform: translateX(-1rem); } }
  .two { display: flex; gap: 0.5rem; margin-top: 0.15rem; }
  .two button { padding: 0.25rem 0.9rem 0.35rem; border: 0; border-radius: 2rem; background: var(--mint); color: var(--navy); font: 600 0.95rem/1.3 var(--body); cursor: pointer; }
  .two button:hover { background: #fff; }
  .trip { position: absolute; left: 0; top: 0; offset-rotate: 0deg; offset-anchor: center; pointer-events: none; box-shadow: 0 0.5rem 1.2rem rgb(20 32 74 / 0.25); }

  @media (max-width: 52rem) {
    .board { grid-template-columns: 3.5rem 1fr; column-gap: 1.1rem; row-gap: 1.4rem; }
    .source { grid-column: 1 / -1; }
    .chips { flex-flow: row wrap; }
    .hub { width: 3.5rem; align-self: start; }
    .ends { grid-column: 2; }
    .win { min-height: 7.4rem; }
    .lines path { stroke-width: 10; }
  }
  @media (prefers-reduced-motion: reduce) { .in { animation: none; } }
</style>
