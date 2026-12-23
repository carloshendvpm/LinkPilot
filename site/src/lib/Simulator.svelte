<script lang="ts">
  import { flip } from 'svelte/animate';
  import { parseLink } from './router.ts';
  import type { Content } from './content.ts';
  import type { Routes } from './routes.svelte.ts';

  let { c, routes }: { c: Content; routes: Routes } = $props();
  // svelte-ignore state_referenced_locally
  let text = $state(c.sim.tries[0]);
  const url = $derived(parseLink(text));
  const hit = $derived(url ? routes.decide(url) : null);
  const slide = () => ({ duration: matchMedia('(prefers-reduced-motion: reduce)').matches ? 0 : 280 });
</script>

<div class="sim">
  <label for="address">{c.sim.field}</label>
  <input id="address" type="url" bind:value={text} spellcheck="false" autocomplete="off" autocapitalize="off" />
  <div class="tries">
    {#each c.sim.tries as t}<button aria-pressed={text === t} onclick={() => (text = t)}>{t.replace('https://', '')}</button>{/each}
  </div>

  <div class="answer {hit ? (hit.to ?? 'ask') : 'bad'}" aria-live="polite">
    <strong>{!hit ? c.sim.bad : hit.to ? c.sim.opens(c.profiles[hit.to]) : c.sim.asks}</strong>
    <span>{!hit ? c.sim.badWhy : hit.rule ? c.sim.because(hit.rule.name) : c.sim.none}</span>
  </div>

  <ol aria-label={c.sim.list}>
    {#each routes.rules as r, i (r.id)}
      <li class={{ hit: hit?.rule?.id === r.id, off: !r.on }} animate:flip={slide()}>
        <input type="checkbox" role="switch" checked={r.on} aria-label={c.sim.on(r.name)} onchange={() => routes.toggle(r.id)} />
        <span class="what"><b>{r.name}</b><code>{r.sub ? '*.' : ''}{r.host}{r.path}</code></span>
        <span class="to"><i class={r.to ?? 'ask'}></i>{r.to ? c.profiles[r.to] : c.sim.ask}</span>
        <span class="move">
          <button aria-label={c.sim.up(r.name)} disabled={i === 0} onclick={() => routes.move(i, -1)}><svg viewBox="0 0 16 10" aria-hidden="true"><path d="M2 8l6-6 6 6" /></svg></button>
          <button aria-label={c.sim.down(r.name)} disabled={i === routes.rules.length - 1} onclick={() => routes.move(i, 1)}><svg viewBox="0 0 16 10" aria-hidden="true"><path d="M2 2l6 6 6-6" /></svg></button>
        </span>
      </li>
    {/each}
  </ol>
</div>

<style>
  label { display: block; margin-bottom: 0.5rem; font-weight: 600; }
  input[type='url'] { width: 100%; padding: 0.85rem 1.1rem; border: 2px solid var(--navy); border-radius: 0.8rem; background: #fff; color: var(--navy); font: 500 1.1rem/1.3 var(--body); }
  .tries { display: flex; flex-wrap: wrap; gap: 0.45rem; margin: 0.7rem 0 1.3rem; }
  .tries button { padding: 0.35rem 0.85rem 0.42rem; border: 0; border-radius: 2rem; background: var(--sky); color: var(--navy); font: 500 0.95rem/1.3 var(--body); cursor: pointer; }
  .tries button:hover { background: #d6dff9; }
  .tries button[aria-pressed='true'] { background: var(--navy); color: #fff; }
  .answer { display: grid; gap: 0.15rem; padding: 1.1rem 1.4rem 1.2rem; border-radius: 1rem; background: var(--navy); color: #fff; }
  .answer strong { font: 700 clamp(1.5rem, 3vw, 2rem)/1.15 var(--display); }
  .answer.work { background: var(--blue); }
  .answer.home { background: var(--orange); color: var(--navy); }
  .answer.study { background: var(--teal); }
  .answer.bad { background: #fde3dc; color: #7a1f0b; }
  ol { margin: 1.3rem 0 0; padding: 0; list-style: none; }
  li { display: grid; grid-template-columns: auto minmax(0, 1fr) auto auto; align-items: center; gap: 1rem; padding: 0.75rem 0.9rem; border-top: 1px solid #d9e0f3; background: #fff; }
  li:first-child { border-top-color: transparent; }
  li.hit { border-radius: 0.7rem; background: var(--sky); box-shadow: inset 0 0 0 2px var(--navy); }
  .what { display: grid; min-width: 0; }
  .what b { font-weight: 650; }
  code { overflow: hidden; color: #56618a; font: 0.88rem/1.4 var(--mono); text-overflow: ellipsis; white-space: nowrap; }
  li.off .what, li.off .to { opacity: 0.45; }
  .to { display: flex; align-items: center; gap: 0.5rem; }
  .to i { width: 0.75rem; height: 0.75rem; border-radius: 50%; background: var(--blue); }
  .to i.home { background: var(--orange); }
  .to i.study { background: var(--teal); }
  .to i.ask { background: none; box-shadow: inset 0 0 0 2px var(--navy); }
  .move { display: grid; }
  .move button { display: grid; place-items: center; width: 2.4rem; height: 1.5rem; border: 0; border-radius: 0.4rem; background: none; color: var(--navy); cursor: pointer; }
  .move button:hover:not(:disabled) { background: #d6dff9; }
  .move button:disabled { opacity: 0.25; cursor: default; }
  .move svg { width: 0.9rem; fill: none; stroke: currentColor; stroke-width: 2.4; stroke-linecap: round; stroke-linejoin: round; }
  [role='switch'] { appearance: none; position: relative; width: 2.4rem; height: 1.45rem; margin: 0; border-radius: 1rem; background: #a3adca; cursor: pointer; transition: background 0.15s; }
  [role='switch']::after { content: ''; position: absolute; left: 0.18rem; top: 0.18rem; width: 1.09rem; height: 1.09rem; border-radius: 50%; background: #fff; transition: transform 0.15s; }
  [role='switch']:checked { background: var(--blue); }
  [role='switch']:checked::after { transform: translateX(0.95rem); }
  @media (max-width: 30rem) { li { gap: 0.65rem; padding-inline: 0.5rem; } .what code { font-size: 0.8rem; } }
</style>
