/**
 * A mesma decisão do app, portada de Sources/LinkPilotCore/Routing.swift.
 * Se a regra mudar lá, mude aqui e em test/router.test.ts.
 */
export type ProfileId = 'work' | 'home' | 'study';
export type Rule = { id: number; name: string; host: string; path: string; sub: boolean; to: ProfileId | null; on: boolean };
export type Decision = { to: ProfileId | null; rule: Rule | null };

export function parseLink(text: string): URL | null {
  const t = text.trim();
  if (!/^https?:\/\/[^/?#]/i.test(t)) return null;
  try {
    const url = new URL(t);
    return url.username || url.password || !url.hostname ? null : url;
  } catch {
    return null;
  }
}

const clean = (host: string) => host.toLowerCase().replace(/\.+$/, '');

export function matches(rule: Rule, url: URL): boolean {
  if (!rule.on) return false;
  const host = clean(url.hostname), domain = clean(rule.host);
  if (host !== domain && !(rule.sub && host.endsWith('.' + domain))) return false;
  if (!rule.path || rule.path === '/') return true;
  // Por segmento: /acme combina com /acme/site, nunca com /acme-extra.
  const prefix = rule.path.replace(/\/$/, '');
  return url.pathname === prefix || url.pathname.startsWith(prefix + '/');
}

/** A primeira regra ligada que combinar vence. Sem regra, pergunta. */
export function decide(url: URL, rules: Rule[]): Decision {
  const rule = rules.find((r) => matches(r, url)) ?? null;
  return { to: rule?.to ?? null, rule };
}

/** "Sempre usar este perfil": cria uma regra exata no topo e tira a exata anterior. */
export function remember(rules: Rule[], host: string, to: ProfileId): Rule[] {
  const domain = clean(host);
  const id = Math.max(0, ...rules.map((r) => r.id)) + 1;
  return [{ id, name: domain, host: domain, path: '', sub: false, to, on: true },
    ...rules.filter((r) => !(clean(r.host) === domain && !r.path && !r.sub))];
}
