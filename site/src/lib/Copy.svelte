<script lang="ts">
  let { text, label, done }: { text: string; label: string; done: string } = $props();
  let ok = $state(false);
  async function copy() {
    try { await navigator.clipboard.writeText(text); ok = true; setTimeout(() => (ok = false), 1800); } catch { /* sem permissão: o texto continua selecionável */ }
  }
</script>

<button class="copy" onclick={copy}><span aria-live="polite">{ok ? done : label}</span></button>
