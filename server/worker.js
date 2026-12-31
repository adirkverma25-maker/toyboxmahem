// Toybox Mayhem relay: routes online-play messages between the players in a room.
// Runs on Cloudflare Workers, with one Durable Object per room code.
//
//   npm install                 (once, in this folder)
//   npm run dev                 -> ws://127.0.0.1:8787/ws   (local, no Cloudflare account needed)
//   npm run deploy              -> wss://toybox-mayhem-relay.<your-account>.workers.dev/ws
//
// It does NOT run the game. One player per room is the HOST (their game runs the real match); the
// others are GUESTS. Guest messages go to the host; host messages go to one guest (`to`) or all of them.
// Message shapes match scripts/net/net_client.gd and the sessions in scripts/net/.
//
// Clients connect to /ws?room=<CODE> and then send {t:"hello", v, name, room, role}. The host can send
// {t:"kick", id} to remove a guest.

const PROTOCOL_VERSION = 153;
const MAX_HUMANS = 8;
const IDLE_KICK_MS = 30_000;

/** Room codes: letters and digits only, upper case, at most 8. */
const roomCode = (s) => String(s ?? '').replace(/[^a-z0-9]/gi, '').toUpperCase().slice(0, 8);
const cleanName = (s) => String(s ?? '').replace(/[^\w \-]/g, '').trim().slice(0, 14) || 'Toy';

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (url.pathname === '/' || url.pathname === '/health') {
      return new Response(`Toybox Mayhem relay is running (protocol ${PROTOCOL_VERSION}).\n`, { headers: { 'content-type': 'text/plain; charset=utf-8' } });
    }
    if (url.pathname === '/match') {
      if (req.method !== 'POST') return new Response('POST required', {status: 405});
      const m = await req.json().catch(() => null);
      if (!m || m.op !== 'find') return new Response('invalid request', {status: 400});
      return directory(env, {op: 'find', protocol: m.protocol, protected: m.protected,
        mode: m.mode, map: m.map, region: req.cf?.continent || 'local'});
    }
    if (url.pathname !== '/ws') return new Response('not found', { status: 404 });
    if ((req.headers.get('Upgrade') || '').toLowerCase() !== 'websocket') return new Response('expected a websocket', { status: 426 });
    const code = roomCode(url.searchParams.get('room'));
    if (!code) return new Response('missing room code', { status: 400 });
    const stub = env.ROOMS.get(env.ROOMS.idFromName(code));
    return stub.fetch(req);
  },
};

/** One room: its host, its members, and the routing between them. */
export class Room {
  constructor(state, env) {
    this.state = state;
    this.env = env;
    this.public = null;
    this.code = '';
    this.host = null;
    /** id -> {id, name, role, ws, seenAt} */
    this.members = new Map();
    this.nextId = 1;
    this.startedAt = Date.now();
    this.idle = null;
  }

  async fetch(req) {
    this.code = roomCode(new URL(req.url).searchParams.get('room'));
    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);
    server.accept();
    this.attach(server, req.cf?.continent || 'local');
    return new Response(null, { status: 101, webSocket: client });
  }

  now() {
    return Date.now() - this.startedAt;
  }

  attach(ws, region) {
    let me = null;
    const send = (m) => raw(ws, JSON.stringify(m));
    const fail = (code, message) => {
      send({ t: 'error', code, message });
      try {
        ws.close(1000, code);
      } catch {}
    };
    ws.addEventListener('message', (ev) => {
      let m;
      try {
        m = JSON.parse(typeof ev.data === 'string' ? ev.data : new TextDecoder().decode(ev.data));
      } catch {
        return;
      }
      if (!m || typeof m.t !== 'string') return;
      if (!me) {
        if (m.t !== 'hello') return;
        if (m.v !== PROTOCOL_VERSION) return fail('version', `Your game is a different version from this server's (${m.v} vs ${PROTOCOL_VERSION}). Update the game.`);
        const code = this.code || roomCode(m.room);
        if (!code) return fail('bad', 'Type a room code.');
        const role = m.role === 'host' ? 'host' : 'guest';
        if (role === 'host') {
          if (this.host) return fail('hostTaken', `Someone is already hosting room ${code}.`);
        } else {
          if (this.public && (m.pool !== this.public.protected || this.members.size >= capacities[this.public.mode])) {
            return fail('pool', 'This queue is unavailable.');
          }
          if (!this.host) return fail('noHost', `Nobody is hosting room ${code} right now.`);
          if (this.members.size >= MAX_HUMANS) return fail('full', `Room ${code} is full (${MAX_HUMANS} players).`);
        }
        me = { id: `p${this.nextId++}`, name: cleanName(m.name), role, ws, seenAt: Date.now() };
        if (role === 'host') this.host = me;
        const peers = [...this.members.values()].map((c) => ({ id: c.id, name: c.name }));
        this.members.set(me.id, me);
        send({ t: 'welcome', id: me.id, room: code, role, hostId: this.host.id, peers });
        const joined = JSON.stringify({ t: 'join', p: { id: me.id, name: me.name } });
        for (const c of this.members.values()) if (c !== me) raw(c.ws, joined);
        this.startIdleCheck();
        return;
      }
      me.seenAt = Date.now();
      if (m.t === 'list' && me === this.host && Object.hasOwn(capacities, m.mode) &&
          maps.includes(m.map) && typeof m.protected === 'boolean' && Number.isInteger(m.free)) {
        this.public = {mode: m.mode, protected: m.protected};
        const players = this.members.size;
        const free = Math.max(0, Math.min(MAX_HUMANS - players, capacities[m.mode] - players, m.free));
        this.state.waitUntil(directory(this.env, {op: 'list', room: this.code, region, players, free,
          ...this.public, protocol: PROTOCOL_VERSION, map: m.map}).then(() => send({t: 'listed'})));
        return;
      }
      if (m.t === 'ping') return send({ t: 'pong', at: m.at, server: this.now() });
      if (m.t === 'kick') {
        // the host removes a guest (Easy Anti-Cheat said so, or an unprotected game joined a protected match)
        const c = me.role === 'host' ? this.members.get(m.id) : null;
        if (!c || c === me) return;
        this.members.delete(c.id);
        const left = JSON.stringify({ t: 'leave', id: c.id });
        for (const o of this.members.values()) raw(o.ws, left);
        try {
          c.ws.close(4003, 'kicked');
        } catch {}
        return;
      }
      if (m.t !== 'relay' || !m.m) return;
      const out = JSON.stringify({ t: 'relay', from: me.id, m: m.m });
      if (me.role === 'guest') {
        if (this.host) raw(this.host.ws, out);
      } else if (m.to) {
        const c = this.members.get(m.to);
        if (c) raw(c.ws, out);
      } else {
        for (const c of this.members.values()) if (c !== me) raw(c.ws, out);
      }
    });
    const gone = () => {
      if (!me || !this.members.has(me.id)) return;
      this.members.delete(me.id);
      if (me === this.host) {
        // the match lives in the host's game: without it the room is over
        this.host = null;
        if (this.public) this.state.waitUntil(directory(this.env, {op: 'leave', room: this.code}));
        this.public = null;
        const left = JSON.stringify({ t: 'hostLeft' });
        for (const c of this.members.values()) {
          raw(c.ws, left);
          try {
            c.ws.close(1000, 'hostLeft');
          } catch {}
        }
        this.members.clear();
      } else {
        const left = JSON.stringify({ t: 'leave', id: me.id });
        for (const c of this.members.values()) raw(c.ws, left);
      }
      if (!this.members.size) this.stopIdleCheck();
    };
    ws.addEventListener('close', gone);
    ws.addEventListener('error', gone);
  }

  startIdleCheck() {
    if (this.idle) return;
    this.idle = setInterval(() => {
      const t = Date.now();
      for (const c of [...this.members.values()]) {
        if (t - c.seenAt > IDLE_KICK_MS) {
          try {
            c.ws.close(1001, 'idle');
          } catch {}
        }
      }
    }, 5000);
  }

  stopIdleCheck() {
    if (this.idle) clearInterval(this.idle);
    this.idle = null;
  }
}

function raw(ws, s) {
  try {
    ws.send(s);
  } catch {
    /* already closed */
  }
}

// Only a room's connected host can publish it. No player names or account IDs enter the directory.
const capacities = { ffa: 15, tdm: 8, gemrun: 12, duo: 10, takeover: 8, conquest: 9 };
const maps = ['bedroom', 'rome', 'toycity', 'valley', 'lantern', 'crossroads'];
function directory(env, message) {
  const stub = env.MATCHES.get(env.MATCHES.idFromName('public'));
  return stub.fetch('https://directory/internal', {method: 'POST', body: JSON.stringify(message)});
}

export class Matchmaker {
  constructor() {
    this.rooms = new Map();
  }

  async fetch(req) {
    const m = await req.json();
    const now = Date.now();
    for (const [code, r] of this.rooms) {
      if (now - r.seen >= 15000) this.rooms.delete(code);
    }
    if (m.op === 'leave') {
      this.rooms.delete(m.room);
      return Response.json({});
    }
    if (m.protocol !== PROTOCOL_VERSION) return Response.json({error: 'version'}, {status: 409});
    if (!maps.includes(m.map) || typeof m.protected !== 'boolean' ||
        (!Object.hasOwn(capacities, m.mode) && !(m.op === 'find' && m.mode === 'quick'))) {
      return Response.json({error: 'invalid search'}, {status: 400});
    }
    if (m.op === 'list') {
      this.rooms.set(m.room, {...m, seen: now});
      return Response.json({});
    }
    // Prefer local, well-populated rooms. Stay on the loaded map to avoid a second loading screen.
    const candidates = [...this.rooms.values()].filter(r => r.free > 0 && r.map === m.map &&
      (m.mode === 'quick' || m.mode === r.mode) && r.protected === m.protected && r.protocol === m.protocol);
    const rank = r => (r.region === m.region ? 100 : 0) + r.players;
    candidates.sort((a,b) => rank(b) - rank(a) || b.seen - a.seen);
    const best = candidates[0];
    if (!best) return Response.json({role: 'host', region: m.region});
    // A short reservation, overwritten by the next host heartbeat.
    best.free--;
    return Response.json({role: 'guest', room: best.room, mode: best.mode, region: best.region});
  }
}
