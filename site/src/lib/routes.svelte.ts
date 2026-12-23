import { decide, remember, type ProfileId, type Rule } from './router.ts';

/** As regras valem para a página toda: o topo, o simulador e a pergunta usam as mesmas. */
export class Routes {
  rules = $state<Rule[]>([]);
  constructor(rules: Rule[]) { this.rules = rules.map((r) => ({ ...r })); }
  decide(url: URL) { return decide(url, this.rules); }
  toggle(id: number) { const r = this.rules.find((x) => x.id === id); if (r) r.on = !r.on; }
  move(i: number, by: number) {
    const next = [...this.rules];
    [next[i], next[i + by]] = [next[i + by], next[i]];
    this.rules = next;
  }
  remember(host: string, to: ProfileId) { this.rules = remember(this.rules, host, to); }
}
