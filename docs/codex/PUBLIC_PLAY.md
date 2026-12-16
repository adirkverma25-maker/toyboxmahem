# Public Play · protocol 140

[Mode picker](screens/menu_play.png) · [Finding players](screens/finding.png)

**Play** opens the map and mode picker. Quick Play accepts any of the six modes on that map. A new host rolls a mode if nobody is available. The host chooses weather, squad and difficulty. **Play with friends** keeps codes and private lobbies. Training stays local.

The relay forwards POST /match searches to the v2 Matchmaker Durable Object. Only a connected room host can list a room through its socket. Listings are ephemeral, refreshed every 5 seconds and discarded at 15 seconds or on host exit. Protocol, protection pool, map and requested mode must match. Prefer the same continent and then the most occupied room. Each lookup reserves one place until the next heartbeat. Room capacity and anti-cheat enforcement still apply. Concurrent searches can start separate hosts during the first heartbeat.

After the map loads, an unsuccessful lookup falls back to local play. A new host normally waits six seconds for company. At 24 seconds the client abandons a stalled search to leave time for local startup. Loading time depends on the device.

A late guest replaces a bot, inheriting the seat's team and score with a fresh spawn. The host sends world changes and active effects with the match state. A departing public guest frees the seat for another bot. A disconnected public player earns one coin per started 30 seconds of play up to the participation bonus and searches again. There is no host migration.

## Reproduce locally

Start an isolated relay with `cd server && npm run dev`. Run `node server/test-relay.mjs` from the root before starting clients. Its localhost checks expect an empty directory. Public builds require the same relay protocol and migration.

Run these from the project root in Bash. The test screen bypasses save writes. Look for matching seat, team, score, weather, broken piece count, events and gadget count. The second copy should requeue when the first closes.

```bash
client() {
  godot --headless -- --screen=queue:"$1" --map=bedroom --server=ws://127.0.0.1:8787 --name="$2" --seconds="$3" --delay="$4" "${@:5}"
}
client tdm First 29 0 --queue-fixture --weather=fall &
client tdm Second 38 20 &
wait
```

For three copies, wait for the previous room to close. Compare the late guest's seat with the refill message and the first guest's roster.

```bash
client gemrun Alder 64 0 --weather=stormy --events=lowgrav &
client gemrun Brook 52 3 &
client gemrun Cloud 14 20 &
wait
```

With port 8798 closed, verify the log says offline and shows a populated match with no network role.

```bash
godot --headless -- --screen=queue:quick --map=bedroom --server=ws://127.0.0.1:8798 --seconds=2
```
