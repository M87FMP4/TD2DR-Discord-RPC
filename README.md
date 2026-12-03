# TD2DR Discord RPC
Made by FakerNull0 and Assasin4568

Using:
- [Neko Presence (Latest Release Version)](https://github.com/nkrapivin/NekoPresence) 
- [disaster2d-oss](https://github.com/teamexeempire/disaster2d-oss)


You can join to somebody or friend, with "Join" button! (Radmin VPN, any public server)

## Changelog

### V5.5

**New**
- Join button. You can invite a friend from Discord and they join your server in one click. It works from any room except the logo and the "connecting" screen (the join waits until the game is ready).
- Radmin VPN support. If you host on localhost, the game finds your Radmin address on its own (a small UDP probe), so nobody has to type an IP. Windows may ask about the network the first time, press "Allow access".
- "Download The Game" button when there is nothing to join.
- Real timers: round time left, waiting room time left, 30s for map voting and for character select.
- Real player count (N of 7) taken from the server, not guessed from puppets. If there are more than 7 players it shows "Unlimited".
- Survivor icons for states: `dead`, `demon`, `escape` for Tails, Knuckles, Eggman, Amy, Cream and Sally. Status text changes too ("Spectating", "Hunting As Demon").
- Results screen shows your own stats:
  - Exe and demon: Kills / Damage / Rings Destroyed / Stunned (+ Life for demon)
  - Survivor (alive, dead, escaped): Life / Danger / Rings / Healed / Dmg Taken / Stuns
  - Healed and Dmg Taken are hidden when they are 0.
  - If you only came from the waiting room, no personal stats, just the round result.
- Waiting room shows the next map.
- New pictures for results (Exe wins / Survivors win / Time over) and a few map variants (Echidna Ruins with crystal + chase).
- Cold start join: the game registers itself in Discord, so the invite can launch it.

**Changed**
- The whole thing was one huge function, now it is split into small ones (`rpc_update`, `rpc_my_character`, `rpc_level_info`, etc.) and the map list lives in one place.
- Presence is not spammed anymore. Big changes are sent right away, small ones at most once per ~20s, so Discord does not rate limit it.
- Create event now has settings (button text and link, debug switch) at the top.
- `np_initdiscord` is called with `false` so NekoPresence does not overwrite the game registration (it was launching Steam for friends).
- Errors are caught and written to the log once, they do not crash the game.
