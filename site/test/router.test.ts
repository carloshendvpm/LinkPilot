import test from 'node:test';
import assert from 'node:assert/strict';
import { decide, matches, parseLink, remember, type Rule } from '../src/lib/router.ts';

const rule = (o: Partial<Rule>): Rule => ({ id: 1, name: '', host: 'github.com', path: '', sub: false, to: 'work', on: true, ...o });
const u = (s: string) => parseLink(s)!;

test('domínio combina por inteiro', () => {
  assert.ok(matches(rule({}), u('https://github.com/x')));
  assert.ok(matches(rule({}), u('https://GitHub.com./x')));
  for (const s of ['https://notgithub.com', 'https://github.com.evil.example', 'https://gist.github.com']) assert.ok(!matches(rule({}), u(s)), s);
});
test('subdomínio só quando pedido', () => {
  assert.ok(matches(rule({ sub: true }), u('https://gist.github.com')));
  assert.ok(!matches(rule({ sub: true }), u('https://notgithub.com')));
});
test('caminho por segmento', () => {
  const r = rule({ path: '/acme' });
  for (const s of ['/acme', '/acme/site', '/acme?x=1']) assert.ok(matches(r, u('https://github.com' + s)), s);
  for (const s of ['/acme-extra', '/', '/x/acme']) assert.ok(!matches(r, u('https://github.com' + s)), s);
  assert.ok(matches(rule({ path: '/acme/' }), u('https://github.com/acme')));
});
test('a primeira regra ligada vence', () => {
  const a = rule({ id: 1, path: '/acme' }), b = rule({ id: 2, to: 'home' }), url = u('https://github.com/acme/site');
  assert.equal(decide(url, [a, b]).to, 'work');
  assert.equal(decide(url, [b, a]).to, 'home');
  assert.equal(decide(url, [{ ...a, on: false }, b]).to, 'home');
});
test('sem regra, ou com regra de perguntar, pergunta', () => {
  assert.deepEqual(decide(u('https://example.com'), [rule({})]), { to: null, rule: null });
  assert.equal(decide(u('https://github.com'), [rule({ to: null })]).rule?.id, 1);
});
test('localhost combina com qualquer porta', () => {
  assert.ok(matches(rule({ host: 'localhost' }), u('http://localhost:5173')));
  assert.ok(!matches(rule({ host: 'localhost' }), u('http://127.0.0.1:5173')));
});
test('recusa endereços inseguros ou incompletos', () => {
  for (const s of ['', 'github.com', 'file:///etc/hosts', 'javascript:alert(1)', 'https://a:b@github.com', 'https://', 'https:///x', 'http://x:99999']) assert.equal(parseLink(s), null, s);
});
test('lembrar cria regra exata no topo sem duplicar', () => {
  const next = remember([rule({ id: 4, host: 'docs.google.com', to: null }), rule({ id: 5, host: 'docs.google.com', path: '/a' })], 'docs.google.com', 'home');
  assert.deepEqual(next.map((r) => [r.id, r.to]), [[6, 'home'], [5, 'work']]);
});
