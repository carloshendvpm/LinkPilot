<script lang="ts">
  let { tile = false }: { tile?: boolean } = $props();
</script>

<svg viewBox={tile ? '61 61 902 902' : '225 180 584 664'} aria-hidden="true">
  {#if tile}<rect x="61" y="61" width="902" height="902" rx="205" fill="var(--navy)" />{/if}
  <path d="M328 748V276M328 615C328 370 707 575 707 327" fill="none" stroke={tile ? 'var(--mint)' : 'currentColor'} stroke-width="77" stroke-linecap="round" />
  <g fill={tile ? '#fff' : 'currentColor'}><circle cx="328" cy="748" r="66" /><circle cx="328" cy="276" r="66" /><circle cx="707" cy="327" r="66" /></g>
</svg>
