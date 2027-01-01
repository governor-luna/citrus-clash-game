# Citrus Clash: Wildlands

Extract `downloads/CitrusClash-Online-Windows.zip` and run `CitrusClash.exe`, or open the `native` project with Godot 4.8 and import the assets.

## Controls
WASD moves; mouse aims. Left click throws/recalls, right click performs melee, Space dodges, F collects weapons. Q/E/R activate the three skills immediately in every form. Tab opens the arsenal, Controls and Transformations tabs. Mouse wheel cycles every collected weapon; 1–5 selects assigned quickslots. Escape pauses.

Collected weapons, equipped weapon, quickslots, rebindable controls, best score and highest transformation mastery save automatically to `%APPDATA%/Godot/app_userdata/Citrus Clash/survival.cfg`. Existing saves migrate without losing equipment. Cooldowns and temporary buffs restart with a new run.

## Inhabited endless world and rivals
The world streams 25 nearby terrain chunks with GPU instancing. It is a local .io-inspired survival game against bots, not online multiplayer. Twelve original animated food characters inhabit regional home positions and fight one another as well as the player. Offscreen residents continue lightweight movement and battles. The bounded regional cache regenerates regions after sufficiently distant travel.

Residents are present when a run begins. During play, actors can activate only outside an expanded camera visibility guard; visible actors cannot be retired. Virtual residents wait outside the guard until a rendered slot becomes available, then walk into view. A maximum of ten rendered rivals keeps costs bounded.

Rivals have aggressive, scavenging, cautious and skirmishing tendencies. They use local line-of-sight awareness, target commitment, reaction delays, imperfect aiming, preferred combat ranges, strafing, cooldown-limited projectile dodges, low-health retreat and safe recovery. They seek visible weapon upgrades and choose alternative routes when stalled. They do not receive global knowledge or player-priority targeting. These are tactical heuristics, not human players or a learning model.

## Transformations: no skill locks
All Q/E/R skills work in the first run. Strength changes their class variants; reaching a higher form saves it for future runs. Legacy mastery becomes transformation strength. Current form and cooldowns appear on compact HUD cards; details appear under Tab → Transformations.

| Strength | Form | Q / Ward | E / Pulse | R / Rush |
| --- | --- | --- | --- | --- |
| 1–2 | Awakened | Absorb a hit | Nearby slow | Haste + triple throw |
| 3–4 | Solar | Adds magnet | Increased reach/duration | Longer duration |
| 5–6 | Storm | Longer protection | Adds damage | Adds frost |
| 7–8 | Astral | Adds healing | Stronger pulse | Adds explosions |
| 9+ | Zenith | Healing/protection | Maximum reach | Adds giant weapons |

Ward cooldown decreases from 12 to 8 seconds by form. Pulse cooldown is 10 seconds; Rush is 18 seconds. Effects remain temporary; ability access is permanent. NPCs use the same form variants.

## Weapons and effects
Sixteen collectible boomerangs use Bronze, Gold, Epic, Legendary and Mythical tiers. Inventory provides rendered previews and five assignable quickslots. Fictional damage values are balanced against speed, handling and return time, not real-world injury measurements.

Weapon auras remain visible while held and while flying. Every thrown weapon leaves a tapered, fading ribbon with a bright core and rarity-dependent width/lifetime. Legendary/mythical weapons have layered energy shells and orbit rings; mythical weapons retain animated flame and spark accents. Ribbon histories are bounded to 27 points and transient skill effects to 16 objects. Powers use rendered icons, energy rings, animated 3D shells and expanding shockwaves. Resolution, MSAA and shadows are preserved.

The HUD uses compact panels, transformation-colored health bars and cooldown cards. World name labels appear only near the pointer; nearby or damaged rivals get small health bars. Weapon information appears in a proximity card instead of permanent floating text. Power drops use their rendered symbols.

## Source and validation
- `native/survival.gd`: gameplay, resident simulation, AI, transformations and tests.
- `native/combat_hud.gd`: styled HUD and selective rival health bars.
- `native/combat_fx.gd`, `energy_aura.gd`, `aura.gdshader`: rendered effects.
- `native/weapon_energy.gd`, `weapon_ribbon.gd`: held/flying energy and trails.
- `native/player_profile.gd`, `inventory_ui.gd`: persistence and arsenal.

Godot 4.8 commands from native:
- `--headless --path . -- --selftest`
- `--path . -- --benchmark`
- `--path . -- --combat-preview`
- `--headless --path . --export-release "Windows Desktop" ../Native-Windows/CitrusClash.exe`

Tests cover combat, local rival targeting, retreat, reaction delay, looting, anti-stuck behavior, offscreen activation/retirement guards, immediate skills, cooldowns, tier variants, legacy mastery, inventory persistence and bounded ribbons. Preview/test paths do not save demonstration unlocks to the player profile.

## Art
Current art is original procedural geometry. No Dragon Ball or Boomerang Fu art/music is included. The previously requested Free3D tree download was blocked by the site's device check and is not included; a separately downloaded Kenney pack is unused.

## Defeat effects and final verification
Defeated fighters squash and tumble for 0.28 seconds, then break into 20–28 instanced, food-colored fragments with gravity, bounce and shrink-out. A colored expanding shockwave and short spark burst finish the effect. The full effect lasts 1.3 seconds and shares the 16-effect budget; deaths get priority. Defeated actors immediately leave combat, and scoring is applied once. Both player and rival defeats use the effect.

Final 35-second full-effects stress run: **50.43 FPS average**, ten active rivals, twelve designs, eight arrival sectors, seven rival eliminations, 83 regional residents and **zero camera-guard activation violations**. Resolution, MSAA and shadows retained. Eight self-test groups passed, including defeat scoring/ownership/debris limits and save/reload. Existing player save hash was unchanged by tests/previews. This is an average on this machine, not a minimum-framerate guarantee.

## Online rooms on Render

The Windows build defaults to wss://citrus-clash-online.onrender.com. Choose **Online friends arena**, select **Create room**, and share the six-character code; friends choose **Join room**. Everyone needs the same Windows build. Server-simulated movement, returning weapon projectiles, damage, respawns, 10 AI rivals, skills, pickups and weapon selection are shared. F collects weapons; 1–5 or mouse wheel switches owned weapons; Q/E/R use skills. Collected weapons and transformation mastery save locally.

This is an early multiplayer implementation rather than feature parity with offline Wildlands: online AI is a separate server-side implementation rather than the identical offline resident simulation; there is no account/cloud save or authenticated anti-cheat. Online collision, melee, dodge and the inventory are available; the match continues while the inventory is open. Rooms are in memory and disappear after everyone leaves or the server restarts. Room codes are bearer access: share them only with trusted friends.

Render's free web service sleeps after inactivity. Normal input during active matches keeps it awake, but an idle server may take about a minute to start. Free service availability and capacity are not guaranteed.

Validation: server tests passed for shared bots, pickups, weapon selection, skills, movement and remote damage. Two exported Windows client processes joined the same deployed room. Public WebSocket tests verified bot/pickup snapshots, powers, weapon projectiles and a weapon collection event.

Online parity update: tree locations are shared deterministically with the server for movement, enemy navigation and projectile collision. Right click melees and deflects; Space dodges. Tab opens the full inventory during online play; players remain vulnerable while it is open. Online HUD now uses compact panels and skill cooldown cards. The server reproduces key AI behaviors but does not run the offline Godot resident simulation. Protocol 2 requires every friend to update their Windows build.

