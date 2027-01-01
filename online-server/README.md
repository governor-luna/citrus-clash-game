# Citrus Clash room server

This WebSocket service runs shared private rooms with up to eight players, ten AI rivals, returning weapons, power pickups, combat, transformations, player respawns, server-authoritative terrain collision, melee, projectile deflection, dodge and local collection saves in the Windows client. Each room lives in server memory and disappears when all players leave or the service restarts. This is an early online implementation: authentication, account-based cloud saves and robust anti-cheat are not implemented. The server uses equivalent local-awareness, target commitment, retreat, recovery, loot-seeking and anti-stuck AI patterns; it is a separate implementation from offline Wildlands, not the identical resident simulation. Never treat untrusted client inventory claims as verified achievements.

Run `npm ci` and `npm start`; `npm test` checks room joining, bot and pickup snapshots, selected weapons, skills, movement, shots and remote damage. Node 20 or newer is required. The server listens on `PORT` and responds to HTTP health checks at `/`.

Deploy to a Render Free Web Service with `npm ci` and `npm start`; choose free explicitly. Connect from the game's Online rooms screen with the service URL using `wss://`. Share the room code with friends. The free service sleeps after 15 minutes without incoming traffic; active players naturally send game input. Starting a sleeping service can take about a minute. No artificial keep-awake service is included.

The Windows client stores collected weapons and highest transformation mastery in its existing local profile. Rooms do not persist after restart. Room codes grant access without account authentication; share codes only with trusted players.

Protocol version 2 is required; all players must update their Windows client together. `node parity-test.js` additionally compares online tree locations with Godot and checks collision, melee, deflection, dodge and AI retreat (requires local Godot).
