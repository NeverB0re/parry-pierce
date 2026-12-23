# Art credits

`art/SpaceRage/` — "Space Rage" sprite pack by **Ravenmore** (http://dycha.net/, https://facebook.com/RavenmoreArt).
Archived reference pack only; excluded from runtime imports and exports by `.gdignore`.
The ship and exhaust were replaced in v0.131, and the remaining shared explosions in v0.134.
No current runtime loader references this pack. Attribution is retained here for the archived files.
The pack does not ship a license text;
it is distributed on OpenGameArt as CC-BY 3.0 — attribution to Ravenmore is required.
(Verify the license on the original download page before any public/commercial release.)
The `.psd` source files are not committed (see `.gitignore`).

`art/original/player/` — project-specific B interceptor, exhaust, defensive/status effects,
and support drone. Art direction and interceptor B selected by the user; image studies and
source sheets generated with the built-in image generation tool, then registered and exported
with offline Godot tools. Source sheets and full prompts: `art/source/player/`.
Runtime files and verification: `docs/ART_player_v0131.md`. These assets do not derive from Space Rage.

`art/original/combat/` — 54 project-specific projectile, beam, warning, impact, damage,
recovery and explosion PNGs. Generated with the built-in image tool, then cropped,
registered, palette-limited and exported with `tools/art/export_combat.gd`.
Source sheets and exact prompts: `art/source/combat/`. Coverage and verification:
`docs/ART_combat_v0134.md`. These assets do not derive from Space Rage.

v0.135 adds the approved directional homing A body and its cyan return variant,
bringing the combat folder to 56 PNGs. Source: `art/source/combat/homing-a-source.png`;
registration: `tools/art/export_homing_a.gd`; full prompt and checks:
`docs/PROJECTILES_v0135.md`.

`art/original/observer/` and `art/original/observer_stage/` — project-specific Observer
boss parts and first-stage industrial ruin materials, connected in v0.138. The user
approved the silhouette and part studies, shoulder-top turrets, and destructible-part
contrast. Source sheets were generated with the built-in image tool and registered,
palette-limited and exported with offline Godot tools. Sources and complete prompts:
`art/source/observer/`. State, coordinate and package checks: `docs/ART_observer_v0138.md`.


v0.139 replaces the Observer hand rig with registered shield-grip and palm-up hands,
and resamples major body parts from clearer source art at twice the cell resolution.
New sources: `hands-source.png`, `body-sharp-source.png` in `art/source/observer/`.
Both use the built-in image tool; exact prompts are in that folder's `PROMPTS.md`.
Verification and rendering evidence: `docs/ART_observer_v0139.md`.


v0.141 adds six projectile contrast variants derived from the existing approved
bolt, small and round-homing sprites, preserving their original opaque colors.
Offline tool: `tools/art/export_projectile_contrast.gd`. No new image generation.
Observer inner outlines are also baked during offline export. See `docs/ART_observer_v0141.md`.

`art/original/effects/` — v0.143 shared VFX, 52 registered 64px PNGs for impact,
parry, intercept, dash/deflection, fire/shockwaves, charge, recovery and smoke.
Three source atlases generated with the built-in image tool; a cyan fire variant
is palette-derived offline. Exact prompts: `art/source/effects/PROMPTS.md`.
Export: `tools/art/export_effects.gd`; verification: `docs/ART_effects_v0143.md`.
The previous v0.134 combat sources and assets are retained.

`art/original/ui/logo.png` — v0.147 independent Parry Pierce pixel wordmark.
Generated with the built-in image tool, inspected for exact lettering and alpha,
cropped and fitted with nearest sampling by `tools/art/export_ui_logo.gd`.
Untouched source and exact prompt: `art/source/ui/`. UI text and controls remain
native Godot components using Galmuri; they are not baked into the image.

`art/original/fortress/` — project-specific fortress body, mechanisms and main weapon,
35 registered PNGs, including articulated rear housings/barrels and supports. Connected in v0.151 and articulated in v0.152.
Source sheets were generated with the built-in image tool from concept-v3 and
registered offline with `tools/art/export_fortress.gd`. Exact source prompts and
revision provenance: `art/source/fortress/`. Assembly and checks: `design/FORTRESS_ART.md`.


`art/original/fortress_stage/` — eight fortress environment/press sprites connected
in v0.153. Source atlas generated with the built-in image tool; exact prompt and
provenance: `art/source/fortress_stage/`. Subdued role-specific palettes and offline
registration: `tools/art/export_fortress_stage.gd`. Rendering and checks:
`design/FORTRESS_v0153.md`. Gameplay geometry and warnings remain code-owned.

`art/pixel/observer.png` — Observer boss parts in the shared pixel spec (`docs/ART_PIXEL.md`).
Drawn entirely by project code (`tools/art/pixel/observer.js`, `export_observer.js`);
no image generation or third-party assets. The user supplied a retro knight picture as a
style reference only.

`art/pixel/fortress.png` — Barrage fortress boss parts in the same pixel spec. Drawn entirely by
project code (`tools/art/pixel/fortress.js`, `export_fortress.js`); no image generation or
third-party assets.

`art/pixel/fx.png`, `art/pixel/palette.png` — ship, projectile, explosion, reticle and warning
sprites plus the shared palette table, in the same pixel spec. Drawn entirely by project code
(`tools/art/pixel/fx.js`, `export_fx.js`); no image generation or third-party assets.
They replace `art/original/player/`, `combat/` and `effects/` in the game; the older files are
kept on disk but no runtime code loads them.
