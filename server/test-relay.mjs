// Checks a running relay: node test-relay.mjs [ws://127.0.0.1:8787]
// Host + guests join a room, messages route the right way, errors, kicks and host-leaving work.
import { Matchmaker } from './worker.js';

const base = (process.argv[2] || 'ws://127.0.0.1:8787').replace(/\/+$/, '');
const V = 149;
const room = 'T' + Math.random().toString(36).slice(2, 7).toUpperCase();

function client(role, name, code = room) {
  const ws = new WebSocket(`${base}/ws?room=${code}`);
  const inbox = [];
  const waiters = [];
  ws.onmessage = (ev) => {
    const m = JSON.parse(ev.data);
    const i = waiters.findIndex((w) => w.pred(m));
    if (i >= 0) waiters.splice(i, 1)[0].resolve(m);
    else inbox.push(m);
  };
  const next = (pred, ms = 4000) => {
    const i = inbox.findIndex(pred);
    if (i >= 0) return Promise.resolve(inbox.splice(i, 1)[0]);
    return new Promise((resolve, reject) => {
      const w = { pred, resolve };
      waiters.push(w);
      setTimeout(() => reject(new Error(`${name}: timed out waiting`)), ms);
    });
  };
  const open = new Promise((r, j) => {
    ws.onopen = () => {
      ws.send(JSON.stringify({ t: 'hello', v: V, name, room: code, role, pool: false }));
      r();
    };
    ws.onerror = () => j(new Error(`${name}: can't connect to ${base}`));
  });
  return { ws, next, open, send: (m) => ws.send(JSON.stringify(m)) };
}

let failed = 0;
const check = (ok, what) => {
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${what}`);
  if (!ok) failed++;
};

try {
  // Exercise directory time boundaries without keeping a network test asleep for 15 seconds.
  const directory = new Matchmaker();
  const query = async data => (await directory.fetch(new Request('https://directory/internal', {
    method: 'POST', body: JSON.stringify({op: 'find', protected: true, mode: 'ffa', map: 'rome',
      protocol: V, region: 'EU', ...data})
  }))).json();
  const clock = Date.now;
  let now = clock();
  try {
    Date.now = () => now;
    await query({op: 'list', room: 'NEAR', players: 1, free: 3});
    await query({op: 'list', room: 'FAR', region: 'AS', players: 6, free: 1});
    check((await query({})).room === 'NEAR', 'prefer local protected hosts');
    check((await query({protected: false})).role === 'host', 'open players cannot see protected hosts');
    now += 14999;
    check((await query({})).room === 'NEAR', 'still listed before timeout');
    now += 1;
    check((await query({})).role === 'host', 'silent rooms expire at 15 seconds');
  } finally {
    Date.now = clock;
  }
  const lonely = client('guest', 'Early');
  await lonely.open;
  const e = await lonely.next((m) => m.t === 'error');
  check(e.code === 'noHost', 'joining a room nobody hosts is refused');

  const host = client('host', 'Hosty');
  await host.open;
  const hw = await host.next((m) => m.t === 'welcome');
  check(hw.role === 'host' && hw.room === room, `host gets welcome for room ${room}`);

  const ticket = {mode: 'gemrun', map: 'bedroom', protocol: V, protected: false};
  const search = (changes = {}) => fetch(base.replace(/^ws/, 'http') + '/match', {
    method: 'POST', body: JSON.stringify({...ticket, op: 'find', ...changes})
  });
  const lookup = async changes => (await search(changes)).json();
  check((await search({protocol: 0})).status === 409, 'reject old queue protocol');
  check((await search({op: 'list'})).status === 400, 'no registration outside a live host socket');
  // Never publish a synthetic room or reserve a player's seat in the live deploy smoke test.
  if (['localhost', '127.0.0.1', '[::1]'].includes(new URL(base).hostname)) {
    check((await lookup()).role === 'host', 'empty queue creates a host');
    host.send({t: 'list', ...ticket, free: 2});
    await host.next(m => m.t === 'listed');
    check((await lookup({protected: true})).role === 'host', 'protected pool stays separate');
    check((await lookup({map: 'lantern'})).role === 'host', 'honor selected map');
    check((await lookup({mode: 'duo'})).role === 'host', 'honor selected mode');
    check((await lookup({mode: 'quick'})).room === room, 'quick play finds a room');
    check((await lookup()).room === room, 'mode search finds a room');
    check((await lookup()).role === 'host', 'reserved seats excluded');
    host.send({t: 'list', ...ticket, free: 1});
    await host.next(m => m.t === 'listed');
    check((await lookup()).room === room, 'heartbeat refreshes seats');
  }
  const host2 = client('host', 'Other');
  await host2.open;
  check((await host2.next((m) => m.t === 'error')).code === 'hostTaken', 'a second host is refused');

  const g1 = client('guest', 'Gus');
  await g1.open;
  const gw = await g1.next((m) => m.t === 'welcome');
  check(gw.hostId === hw.id && gw.peers.some((p) => p.name === 'Hosty'), 'guest welcome lists the host');
  check((await host.next((m) => m.t === 'join')).p.name === 'Gus', 'host hears the guest join');

  const g2 = client('guest', 'Gwen');
  await g2.open;
  const g2w = await g2.next((m) => m.t === 'welcome');
  await host.next((m) => m.t === 'join');
  await g1.next((m) => m.t === 'join');

  g1.send({ t: 'relay', m: { g: 'gstate', s: { x: 1 } } });
  const r1 = await host.next((m) => m.t === 'relay');
  check(r1.from === gw.id && r1.m.g === 'gstate', 'guest -> host relay');

  host.send({ t: 'relay', m: { g: 'snap', tick: 1 } });
  const [a, b] = await Promise.all([g1.next((m) => m.t === 'relay'), g2.next((m) => m.t === 'relay')]);
  check(a.m.g === 'snap' && b.m.g === 'snap', 'host broadcast reaches both guests');

  host.send({ t: 'relay', to: g2w.id, m: { g: 'ev', ev: { e: 'impulse' } } });
  check((await g2.next((m) => m.t === 'relay')).m.g === 'ev', 'host -> one guest');

  const t0 = Date.now();
  g1.send({ t: 'ping', at: 123 });
  const pong = await g1.next((m) => m.t === 'pong');
  check(pong.at === 123 && typeof pong.server === 'number', `ping/pong (${Date.now() - t0} ms round trip)`);

  g2.ws.close();
  check((await host.next((m) => m.t === 'leave')).id === g2w.id, 'host hears a guest leave');

  // anti-cheat removal: a guest can't kick anyone; the host's kick drops the guest even if it ignores it
  const g3 = client('guest', 'Sly');
  await g3.open;
  const g3w = await g3.next((m) => m.t === 'welcome');
  await host.next((m) => m.t === 'join' && m.p.id === g3w.id);
  g3.send({ t: 'kick', id: g1.id || gw.id });
  g1.send({ t: 'ping', at: 7 });
  check((await g1.next((m) => m.t === 'pong')).at === 7, "a guest's kick does nothing");
  const closed = new Promise((r) => (g3.ws.onclose = (ev) => r(ev.code)));
  host.send({ t: 'kick', id: g3w.id });
  check((await host.next((m) => m.t === 'leave')).id === g3w.id, 'host kicks a guest: everyone hears them leave');
  check((await closed) === 4003, 'the kicked guest is disconnected (code 4003)');

  host.ws.close();
  check((await g1.next((m) => m.t === 'hostLeft')).t === 'hostLeft', 'guests are told when the host leaves');

  const bad = client('host', 'Old', room + 'X');
  bad.ws.onopen = () => bad.ws.send(JSON.stringify({ t: 'hello', v: 2, name: 'Old', room: room + 'X', role: 'host' }));
  check((await bad.next((m) => m.t === 'error')).code === 'version', 'an older game version is refused');
} catch (err) {
  console.log('FAIL', err.message);
  failed++;
}
console.log(failed ? `${failed} check(s) failed` : 'relay OK');
process.exit(failed ? 1 : 0);
