# Gem Run playtest

Four squads race to open one vault, carry its gem to a bank and hold the bank at payout. Select **Play → Gem Run**. A full lobby has twelve toys, including bots. The existing relay supports up to eight human players.

## What changed

The old Play screen offered two territory modes. Both rewarded staying in a zone. Gem Run gives a squad a reason to cross the map together, then turns the same squad into defenders. The bank timer keeps running through every steal. A squad trailing by one payout can force a draw or win in overtime.

[Original mode picker](screens/before.png)

![A vault on the play rug with the ATM equipped](screens/vault.png)

The marker follows the prize. Its carrier sees the bank instead. **Inspect** throws the gem. **Crouch + Inspect** drops it. Losing a carrier leaves the prize in play. If a loose gem goes untouched for 30 seconds, a new vault appears elsewhere.

![The bank belongs to Clover, who can win at the next payout](screens/bank.png)

All four scores stay visible. The owner’s color lights the bank. The upper meter tracks the payout even as a second strip shows a steal. The last five seconds have a distinct sound. The screenshots above are staged in-engine views from the Bedroom demo with the ATM equipped.

## What to test next

The solo bot test formed four equal squads and completed a $10,000 payout. Two local clients also joined a room with ten bots. That short test finished at the vault, so it does not establish how often live squads can break a stalemate. During human playtests, measure the time to first deposit and the share of matches ending tied. Check routes to raised vaults on the other three maps, especially after a collapse.

The rules test covers contested rings, throws, drops, carrier replication, steals, overtime and victory. The relay and clients must both use protocol 136. No public relay deployment is included.
