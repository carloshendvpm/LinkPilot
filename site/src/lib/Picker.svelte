<script lang="ts">
  import Mark from './Mark.svelte';
  import { HOSTS, type Content } from './content.ts';
  import type { ProfileId } from './router.ts';
  import type { Routes } from './routes.svelte.ts';

  let { c, routes }: { c: Content; routes: Routes } = $props();
  const ids: ProfileId[] = ['work', 'home', 'study'];
  let turn = $state(0), always = $state(false), to = $state<ProfileId | null>(null), seen = false;
  let again = $state<HTMLButtonElement>();
  const host = $derived(HOSTS[turn % HOSTS.length]);

  function choose(p: ProfileId) {
    if (to) return;
    to = p;
    if (always) routes.remember(host, p);
  }
  function next() { turn++; always = false; to = null; }
  function key(e: KeyboardEvent) {
    const i = Number(e.key) - 1;
    const typing = e.target instanceof HTMLInputElement && e.target.type !== 'checkbox';
    if (seen && !typing && !e.metaKey && !e.ctrlKey && !e.altKey && ids[i]) choose(ids[i]);
  }
  function watch(el: Element) {
    const io = new IntersectionObserver(([x]) => (seen = x.isIntersecting), { threshold: 0.4 });
    io.observe(el);
    return () => io.disconnect();
  }
</script>

<svelte:window onkeydown={key} />

<div class="dialog" {@attach watch}>
  <p class="brand"><Mark />LinkPilot</p>
  <h3>{c.pick.title}</h3>
  <p class="host">{host}</p>
  <div class="list">
    {#each ids as p, i}
      <button class={[p, { on: to === p }]} disabled={!!to && to !== p} onclick={() => choose(p)}>
        <span class="face">{c.profiles[p][0]}</span><b>{c.profiles[p]}</b><kbd>{i + 1}</kbd>
      </button>
    {/each}
  </div>
  <label><input type="checkbox" bind:checked={always} disabled={!!to} />{c.pick.always}</label>
  <div class="after" aria-live="polite">
    {#if to}
      <p>{always ? c.pick.ruled(host, c.profiles[to]) : c.pick.done(host, c.profiles[to])}</p>
      <button class="again" bind:this={again} onclick={next}>{c.pick.again}</button>
    {:else}<p>{c.pick.hint}</p>{/if}
  </div>
</div>

<style>
  .dialog { width: 100%; max-width: 33rem; padding: clamp(1.4rem, 4vw, 2.2rem); border-radius: 1.3rem; background: #fff; box-shadow: 0 2.5rem 5rem -1.5rem rgb(20 32 74 / 0.35); }
  .brand { display: flex; align-items: center; gap: 0.5rem; color: var(--blue); font-weight: 700; }
  .brand :global(svg) { width: 1.1rem; }
  h3 { margin: 0.9rem 0 0.3rem; font: 800 clamp(1.6rem, 4vw, 2.1rem)/1.1 var(--display); letter-spacing: -0.015em; }
  .host { font-weight: 600; }
  .list { display: grid; gap: 0.55rem; margin: 1.3rem 0 1.1rem; }
  .list button { display: flex; align-items: center; gap: 0.9rem; padding: 0.7rem 1rem 0.7rem 0.7rem; border: 0; border-radius: 0.9rem; background: var(--sky); color: var(--navy); font: 500 1.05rem/1.2 var(--body); text-align: left; cursor: pointer; transition: opacity 0.15s; }
  .list button:hover:not(:disabled) { background: #d6dff9; }
  .list button:disabled { opacity: 0.4; cursor: default; }
  .list button.on { box-shadow: inset 0 0 0 3px var(--blue); }
  .face { display: grid; place-items: center; width: 2.6rem; height: 2.6rem; border-radius: 0.75rem; background: var(--blue); color: #fff; font: 700 1.2rem/1 var(--display); }
  .home .face { background: var(--orange); color: var(--navy); }
  .study .face { background: var(--teal); }
  kbd { display: grid; place-items: center; width: 2rem; height: 2rem; margin-left: auto; border-radius: 0.45rem; background: #fff; box-shadow: 0 2px 0 #b6c2e6; font: 650 1rem/1 var(--body); }
  label { display: flex; align-items: center; gap: 0.6rem; cursor: pointer; }
  label input { width: 1.15rem; height: 1.15rem; flex: none; accent-color: var(--blue); }
  .after { min-height: 5.4rem; margin-top: 1.1rem; color: #46517a; }
  .again { margin-top: 0.6rem; padding: 0.45rem 1.1rem 0.52rem; border: 0; border-radius: 2rem; background: var(--navy); color: #fff; font: 600 1rem/1.3 var(--body); cursor: pointer; }
  .again:hover { background: var(--blue); }
</style>
