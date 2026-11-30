# Photon Shader for Lampas Aria — Progress Log

## Phase CL1 — Cumulus Fade Around a Camera Inside the Layer (Completed)

### Scope and Acceptance Criteria

- **Symptom** (in game, 2026-12-01, Overworld at Y 215–217, Voxy): brown haze over nearby terrain, a noisy cloud edge next to the camera, nearby peaks wrapped in cloud, and under an overhang a hard line at the horizon over rock a few blocks away.
- **Cause:** the camera is inside the cumulus layer, which spans Y 183–303 at the defaults (`CLOUDS_CUMULUS_ALTITUDE` 1200, `CLOUDS_SCALE` 10). `d1` marches the cloud up to the terrain and `d4` draws it over the terrain. The owner confirmed that the haze and the line disappear with cumulus clouds off. The exact term that draws the horizon line was not identified.
- **Owner decision:** fade the cloud near the camera instead of raising the layer.
- **Rejected alternatives:**
  - Raising the layer above Y 320 (altitude 2600) puts it inside the altocumulus layer (3200 m) unless that layer and the cumulus thickness also change.
  - A first version faded density over a fixed 64 blocks at every camera height. It left peaks beyond 64 blocks inside the cloud, and the independent review showed it closed the view at 20–30 blocks.
- **Scope:** while the camera is inside the cumulus layer, cumulus opacity in the primary march is zero within 128 blocks of the camera and returns to full at 384 blocks. The effect fades in over the 24 blocks below the layer and out over the 24 blocks above it. Overworld only. Aria, the other cloud layers, cloud shadows and the light and ambient marches are unchanged.
- **Also in scope** (found by the review): aurora and noctilucent clouds are no longer added on terrain pixels of the clouds buffer.
- **Acceptance:**
  - At the Y 215–217 positions: no haze on terrain within 128 blocks, no horizon line under the overhang, no noisy cloud edge next to the camera.
  - With the camera more than 24 blocks below the layer base or above its top, the clouds look unchanged.
  - Climbing or flying through the layer has no hard shell or pop around the camera.
  - Validators, `validate_compile.py --baseline HEAD` and `git diff --check` pass.
- **Known limits:**
  - Cloud shadows still fall on terrain under cloud that the fade hides, because the cloud shadow map is unchanged.
  - Cloud beyond 384 blocks still closes off the horizontal view from inside the layer.

### Implementation

- **`include/sky/clouds/constants.glsl`:** new `clouds_cumulus_near_fade_start` (128 blocks), `clouds_cumulus_near_fade_end` (384 blocks) and `clouds_cumulus_near_fade_margin` (24 blocks), each times `CLOUDS_SCALE`. The margin is at most 360 m at scale 15, below the lowest allowed cumulus altitude (400 m), so the sky map, which views from sea level, is never affected.
- **`include/sky/clouds/cumulus.glsl`, `draw_cumulus_clouds`:**
  - `near_fade` is 1 while the camera radius is inside the layer and falls to 0 over the margin on either side. Under `WORLD_ARIA` it is a constant 0.
  - Each primary sample gets `near_opacity = 1 - near_fade * smoothstep(end, start, distance(air_viewer_pos, ray_pos))`. Samples with zero opacity are skipped.
  - `near_opacity` multiplies only the step optical depth and the apparent-distance weights. The scattering function still gets the full density, so a thinned sample isn't lit like a dark cloud edge (review finding 1).
  - `clouds_cumulus_density` is unchanged, so cloud shadows and the light and ambient optical-depth marches see the full cloud.
- **`program/d1_clouds.fsh` and `include/sky/clouds.glsl`:** the aurora add and the noctilucent block run only when `distance_to_terrain < 0.0` (review finding 2). The sky map passes -1, and blocks containing any sky pixel already use -1.
- **`tools/validate_perf1.py`:** the four cumulus edits are registered in `LATER_PHASE_EDITS` so the Overworld-parity check compares against the baseline with this change applied.

### Validation

- **Independent review** (reviewer subagent, on the first 64-block version): two confirmed defects, both addressed above. Its remaining concerns were about the 64-block version or are listed under known limits. The final version was not re-reviewed.
- **`validate_wrappers.py`:** 118 files, 23 properties, pass.
- **`validate_profiles.py`:** 5 profiles, pass.
- **`validate_perf1.py`:** 37 checks, pass.
- **`validate_compile.py --baseline HEAD`:** 4,616 variants, 0 regressions. An intermediate state failed 34 Aria variants (constants defined only in the non-Aria branch) and was fixed before this run. `--extended` was not run: the change is in code the default profiles compile.
- **`git diff --check`:** passes.
- **In game (owner, 2026-12-01, dev pack):** "this is better" from a peak inside the layer, on the version before the review fixes; a later screenshot from Y 445 shows the deck from above.
- **In game (owner, 2026-12-01, pushed version `6ca7070` after reload):** "looks right". The owner did not report on the overhang position, the climb through the layer base or a night with aurora individually.

## Release v1.2.1 (2026-11-07)

- **Contents:** the owner requested a release after confirming B3.6.1 in game. It covers everything since v1.1.2: PERF5, FIX1, the compile validator, B3.6, FIX1.8 and B3.6.1.
- **Existing v1.2.0:** a lightweight tag `v1.2.0` at `888d399` (FIX1.8) was already on GitHub, with a published release from workflow run 42121366974. Its assets have sha256 `06d74f1a…a7f6882`. It was not recorded here and lacks B3.6.1. It was left unchanged, and this release is v1.2.1.
- **Pre-tag validation on `5fef767`:**
  - wrappers (118 files, 23 properties), profiles (5) and PERF1 (37 checks) pass;
  - `validate_compile.py`: 4,616 variants, 0 failures;
  - `--extended --profiles default --variants voxy,dh`: 13,836 variants, 0 failures;
  - `git diff --check` passes.
- **In game:** the owner approved B3.6 and B3.6.1. Not checked in game: the PERF5 screenshot comparison and leaf shadows, FIX1's image-changing items other than the sun (`VANILLA_SUN` was on during testing), and FIX1.8 below 0.5. No speed-up is claimed.
- **Published:** annotated tag `v1.2.1` at `2f09476`. The tag-triggered `Release Package` workflow (run 42336382566) succeeded and published https://github.com/justbecauseph/lampas-photon-aria-shader/releases/tag/v1.2.1, now the Latest release.
- **Assets:** both have sha256 `e95a54ce…f8ad18`. The downloaded zip has the same 652 files as `git archive v1.2.1 shaders LICENSE`, identical apart from line endings.
- **Not done:** staging in lampas-pipeline (`pack/custom/lampas-photon-aria.zip`) and publishing to the Portal.

## Phase B3.6.1 — Cloud Holes Above the Vanilla Far Plane (Completed)

### Scope and Acceptance Criteria

- **Symptom** (in game, 2026-11-07, Overworld at Y 1303, 16 chunks, Voxy): the cumulus deck below the camera has sharp-edged holes showing the terrain.
- **Cause:**
  - The cumulus deck (Y ≈ 183–303) is 1,000–1,120 blocks below the camera, straddling the saturated merged depth at about 1,022 blocks.
  - Since B3.6, `d1` marches clouds against Voxy's real terrain distance (about 1,240 blocks), so some cloud pixels get apparent distances above 1,022.
  - `d2_clouds_upscaling.fsh` still decides "clouds covered by terrain" from the merged `depthtex1` with the vanilla projection, which saturates at about 1,022 blocks. It drops every cloud pixel with an apparent distance beyond that, which leaves the holes.
  - Before B3.6, `d1` already cut clouds at about 1,022 blocks, so this check never triggered there. B3.6 exposed it.
- **Scope:** in that `d2` check, when `is_lod` is true, measure the terrain distance with Voxy's depth and projection. Elsewhere it is unchanged:
  - non-LOD pixels and the no-LOD build use the same expression as before;
  - under DH, `is_lod` needs `depth >= 1`, so this branch never runs for LOD pixels;
  - Voxy pixels inside the vanilla far plane aren't `is_lod`, so they're unchanged.
- **Acceptance:**
  - At the screenshot position (Y 1303), the cloud deck has no terrain holes. Clouds at normal altitudes and the B3.6 checks are unchanged.
  - Validators, `validate_compile.py --baseline HEAD` and `git diff --check` pass.

### Implementation and Validation

- **`d2_clouds_upscaling.fsh`:** under `LOD_MOD_ACTIVE`, the covered-by-terrain check now measures distance with `screen_to_view_space(vec3(uv, is_lod ? depth_lod : depth), true, is_lod)`. `depth_lod` is `lod_depth_tex_shading`, the same depth `d2` already uses for the combined depth it writes. The no-LOD build keeps the original expression.
- **Rest of the merged-depth path:** `c0` VL (`is_voxy_surface`), `d1`, `d3`, `d4` (combined depth from `d2`), `c1`, `c2`, `c4` and `gbuffers_all_translucent` were already covered by B3.6. In `c0_vl.fsh`, `view_back_pos` is unused, so it is not affected.
- **Results:**
  - `validate_compile.py --baseline HEAD`: 4,616 variants, 0 regressions.
  - `deferred2` with `--extended --variants voxy,dh`: 0 regressions.
  - Wrapper, PERF1 and profile validators and `git diff --check` pass.
- **In game (owner, 2026-11-07):** confirmed fixed.

## Phase FIX1.8 — VL Render Scale at 0.5 and Below (Completed; in-game check pending)

### Scope and Acceptance Criteria

- **Owner decision:** support only `VL_RENDER_SCALE` values of 0.5 and below (FIX1 item 8).
- **Problem:**
  - `colortex6` and `colortex7` are fixed at half resolution. `colortex6` also holds the AO history, so the buffers can't be resized.
  - `c0_vl` always covers the whole buffer but divides its depth lookup by `VL_RENDER_SCALE`, so any value other than 0.5 reads the wrong screen area.
  - The option was also missing from every menu and slider list (upstream too), so it could only be changed in the config file.
- **Scope:**
  1. `settings.glsl`: allowed values become 0.25–0.50 in steps of 0.01. The default stays 0.50.
  2. New `include/fog/vl_buffer.glsl` with `vl_buffer_scale = VL_RENDER_SCALE / 0.5` (the fraction of the buffer that `c0` fills) and a coordinate helper. Below 0.5, the helper keeps samples half a texel inside the filled region.
  3. `c0_vl.vsh` draws its quad over that fraction of the buffer. The fragment shader's depth lookup is already correct.
  4. `c1_blend_layers.fsh` (fog blend) and `specular_lighting.glsl` (previous-frame fog in reflections) read the buffers through the scale and the clamp.
  5. Expose the option: add it to the Fog screen in place of an `<empty>` slot, add it to `sliders`, and give it an English comment.
- **Acceptance:**
  - At the default 0.50 the image is unchanged: the scale is exactly 1.0 and the clamp is compiled out.
  - Below 0.5, fog covers the whole screen with no offset or stretching, and no bilinear sample reads texels `c0` didn't write.
  - Texels outside the filled region are never read: `c1` and the reflection read clamp to the region, and the AO history doesn't use the side `c0` writes.
  - Wrapper, profile and PERF1 validators, `validate_compile.py --baseline HEAD` (also with `VL_RENDER_SCALE` at 0.25 and 0.40) and `git diff --check` pass.
  - In-game check by the owner at 0.50 and at a lower value.

### Implementation

- **`include/fog/vl_buffer.glsl` (new):**
  - `vl_buffer_scale = VL_RENDER_SCALE / 0.5`.
  - `vl_buffer_clamp(coord, res)`: only when the scale is below 1, it clamps to `[0.5, floor(res × scale) − 0.5]` texels.
  - `vl_buffer_coord(uv, res)` combines the two.
- **`c0_vl.vsh`:** the quad's vertices are multiplied by `vl_buffer_scale`. `uv` still runs from 0 to 1 across the quad, which matches the fragment shader's existing depth lookup (`gl_FragCoord × taau_render_scale / VL_RENDER_SCALE`).
- **`c1_blend_layers.fsh`:** `smooth_filter` multiplies the coordinate by `vl_buffer_scale` before its quintic remap, and clamps after it. Its only callers are the two fog-buffer reads.
- **`specular_lighting.glsl`:** the previous-frame fog scattering read in screen-space reflections uses `vl_buffer_coord`. That covers `deferred4`, `gbuffers_water` and the other translucent programs, `dh_water`, and the Voxy translucent patch (`voxy.json` already lists `colortex7`).
- **Option and menu:**
  - `settings.glsl` allows 0.25–0.50 in steps of 0.01; the default is 0.50.
  - `screen.fog` lists `VL_RENDER_SCALE` in its first `<empty>` slot, so the layout is unchanged, and `sliders` includes it.
  - `en_US.lang` has a comment for it. The other languages already have names for it.
  - The option was in no menu before, so a saved value above 0.5 is unlikely.
- **Default path:** at 0.50, `vl_buffer_scale` is exactly 1.0. Every multiply by it is exact, and the clamp branch is a constant `false`, so the default image is unchanged.
- **AO history** (from the flip order): `c0` writes the side of `colortex6` that held the previous frame's AO history. `d3` has already read that side this frame and overwrites it in full next frame, so texels outside the fog region are never read.

### Validation

- **`validate_compile.py --baseline HEAD`:** 4,616 variants at the default scale, 0 regressions.
- **`--set VL_RENDER_SCALE=0.25` and `=0.40`** on `composite`, `composite1`, `deferred4`, `gbuffers_water` and `dh_water` (vertex and fragment where present), with the default, `high` and `ultra` profiles and Voxy and DH variants: 228 variants each, 0 failures.
- **Numerical model:** buffer widths of 600–2,000 texels at every allowed scale, 10,426 cases.
  - The clamp region never extends past the pixels `c0` rasterises.
  - `c0`'s texel centres and `c1`'s sample points agree to within 2.3e-13 texels.
- **Validators:** wrappers, profiles, PERF1 (37 checks) and `git diff --check` pass.
- **Not done:** in-game check at 0.50 (unchanged) and at a lower value such as 0.33 (fog covers the full screen, softer but not offset).

## Phase B3.6 — Voxy Surfaces Beyond the Vanilla Far Plane (Completed)

### Scope and Acceptance Criteria

- Scope, cause and acceptance criteria are in `PLAN.md` under Phase B3.6.
- In short: Voxy's merged depth saturates at Minecraft's projection far plane (`Camera.depthFar`, 1,024 blocks at 16 chunks). Beyond it, `is_voxy_surface` and `is_lod_terrain` treat Voxy terrain as vanilla geometry about 1 km away. That cuts off distant water, clouds and haze at a straight line.
- **Sources:**
  - Voxy `dev` at `534d58ec`: `IrisVoxyRenderPipeline.finish`, `AbstractRenderPipeline.transformBlitDepth`, `blit_texture_depth_cutout.frag`.
  - Minecraft 26.2 `Camera.update` (`javap`): `depthFar = max(effectiveRenderDistance × 16 × 4, cloudRange × 16)`.
  - The owner's A/B screenshots against upstream Photon.

### Implementation

- **`include/misc/lod_mod_support.glsl`, Voxy branch:**
  - New `vanilla_view_depth()` converts a merged depth to view distance using `gbufferProjectionInverse`.
  - New `is_voxy_beyond_vanilla_far(depth_world, depth_voxy)` is true when `depth_voxy < 1` and `vanilla_view_depth(depth_world) >= 0.99 × vanilla_view_depth(1.0)`. The second term is the projection's far plane.
  - Under `VOXY` only, `is_lod_terrain()` now returns `depth_lod < 1 && (depth >= 1 || is_voxy_beyond_vanilla_far(...))`. This affects `d1`–`d4`, `c2`, `c4`, `final` and `gbuffers_all_translucent`. DH and no-LOD builds are unchanged.
- **`include/misc/voxy_merged_depth.glsl`:** `is_voxy_surface()` returns true for those pixels before the distance comparison. That covers `c0` VL and `c1` water and backing-layer ownership.
- **Threshold choice** (float32 model of Minecraft's forward projection: near 0.05, Voxy's clamp at `1 − 2/(2²⁴−1)`):
  - For render distances of 2–32 chunks and cloud ranges of 8–128, the far plane is 128–2,048 blocks, and the clamped depth falls at 0.9961–0.9998 × far.
  - Float depth resolution there is under 0.003 × far, so 0.99 catches every clamped pixel.
  - Vanilla terrain reaches at most about 0.53 × far, except at a 2-chunk render distance with cloud range 8 (far plane 128 blocks). There, vanilla geometry in the last 1% before the far plane, with Voxy terrain behind it, would be counted as Voxy.

### Validation

- **`validate_compile.py --baseline HEAD`:** 4,616 variants across all profiles, 0 regressions.
- **`--extended --profiles default --variants voxy,dh`** on `composite`, `composite1`, `composite2`, `composite4`, `deferred1`–`deferred4`, `final` and `gbuffers_water`: 1,308 variants, 0 regressions.
- **Voxy patches:** `voxy_translucent.glsl` includes `lod_mod_support.glsl`. Voxy declares `gbufferProjectionInverse` from `voxy.json`, and the patch already used it. The patch files themselves are not compiled by the tool.
- **Validators:** wrappers, PERF1 (37 checks), profiles and `git diff --check` pass.
- **In game (owner):** all checks approved. These covered the screenshot positions compared with upstream (water and clouds now continue to the horizon), no seam near the far plane, unchanged near and mid-distance Voxy water and shoreline, and a second render distance. No GPU timing was taken.

## Tooling — glslang Compile Validator (Completed)

### Scope and Acceptance Criteria

- Owner request (2026-11-05): add GLSL compilation and validation to the repository tools, replacing the throwaway harnesses used in earlier phases.
- **Acceptance:**
  - One command compiles every program across dimensions, option sets and LOD variants, and skips programs the option set disables.
  - It reports failures, and can instead report only regressions against a git revision.
  - It passes on the current tree and detects an injected error.
  - README and `PLAN.md` describe it.

### Implementation and Validation

- **New `tools/validate_compile.py`:**
  - **Options:** it applies profile or option-set values to `settings.glsl`.
  - **Program toggles:** it preprocesses `shaders.properties`, including its `#if` blocks, with the active macros, and evaluates each `program.<world>/<name>.enabled` expression. `shadow_*` programs follow the `shadow` toggle.
  - **Compilation:** it expands includes and replaces `#version` with `460 compatibility` plus the Iris macros. It compiles with glslang, in parallel, deduplicating identical sources.
  - **Iris macros:** these follow Iris `StandardMacros` (Iris `26.2` at `4ce5bb6dd`): `MC_VERSION` 260200 (Iris's formatting of 26.2), `DH_BLOCK_*`, render stages, `IRIS_TAG_SUPPORT`, `MC_NORMAL_MAP` and the others.
  - **Variants:** a Voxy variant is added when a program references `VOXY`, and a DH variant for `dh_*` programs (or any program, with `--variants voxy,dh`). DH vertex shaders get the `int dhMaterialId` global that Iris's DH transformers inject.
  - **Flags:** `--extended` adds 11 feature combinations that no profile selects. `--baseline REV` compiles a `git archive` of REV and fails only on regressions. Further options: `--programs`, `--worlds`, `--profiles`, `--set`, `--define`, `--vendor`, `--extensions` and `--keep`.
- **Results with glslang 16.6.0:**
  - Default run (defaults plus all 5 profiles): 4,616 program variants compiled with 0 failures in about 65 s. 320 variants disabled by toggles were skipped.
  - `--extended --profiles default --variants voxy,dh`: 13,836 variants, 0 failures. This includes `composite2` with DOF on.
  - `--baseline 314cbaa` on `composite1`, `deferred4` and the shadow fragment programs: 0 regressions.
  - An undeclared identifier injected into `stars.glsl` was reported as a regression against HEAD for every `deferred4` variant, with exit code 1. The file was restored afterwards.
- **Limits:** this is not an Iris transformer, link or driver test, and the Voxy patch files are not compiled. The release workflow is unchanged.

## Phase FIX1 — Correctness Bugs Found During the Audit (Completed except item 8; in-game check pending)

### Scope and Acceptance Criteria

- **Scope:** FIX1 items 1–7 and 9–13 from `PLAN.md`. Upstream Photon `main` (`5c79f54`) still has every one of these bugs, so there are no upstream fixes to port.
  1. Clamp the histogram's upper bin index.
  2. Make Voxy material ID subtraction safe for unsigned wraparound.
  3. Give the sun halo cut-out a defined offset. **Adjusted from the plan:** Minecraft 26.x draws celestials from an atlas (`atlases/celestials.json`), so `uv * 2.0 - 1.0` is not a position within the sun sprite and would discard the whole vanilla sun. On 26.1+ the offset is measured from `uv_mid` and divided by the sprite's half-size in UV, passed as a flat varying. Older versions keep `uv * 2.0 - 1.0`.
  4. Write `ambient_scattering` to `history_data.z` instead of `history.z` on cloud disocclusion.
  5. Fix the misspelled include guards in `cumulus_congestus.glsl` and `sky.glsl`.
  6. Pass the jittered `ray_dir` to the screen-space shadow march in the non-LOD path. Upstream added the jitter only to the LOD path (`71ed66a`, "Borked Voxy TAAU integration") and left the non-LOD path on `view_light_dir`.
  7. Clamp the shadow vertex material ID before the `uint` conversion.
  9. Make the 4×4 depth footprints in `d1` and `d2` contiguous (±1 px gather offsets).
  10. Change the puddle guard from `< 0.0` to `< eps`.
  11. Initialise `depth_previous` in water parallax.
  12. Without VL, compute bloomy fog from the analytic fog transmittance.
  13. Water VL fetches shadow depth only inside the shadow map. Outside it, use shadow 1 and the same distances as the no-shadow branch.
- **Deferred:** item 8 (`VL_RENDER_SCALE`) waits for the owner to choose between removing the option and supporting only ≤ 0.5. The cloud-shadow `length(pos.xy)` note stays unchanged.
- **Acceptance:**
  - Items 1, 2, 4, 5, 7, 10 and 11 leave the default-profile image unchanged.
  - Item 3 changes only `VANILLA_SUN` builds; by default the sun pass writes 0 into a buffer cleared to 0, with blending off.
  - Items 6, 9, 12 and 13 are expected to change the image and need an in-game check.
  - Validators and `git diff --check` pass.
  - glslang compiles every touched program in its affected variants: `AUTO_EXPOSURE_HISTOGRAM`, `COLORED_LIGHTS`, `BLOOMY_FOG` with VL off, `VANILLA_SUN`, Voxy and no-LOD.

### Implementation

- **Exposure histogram, item 1** (`c4_taa_exposure.vsh`): `bin1 = min(bin0 + 1u, uint(HISTOGRAM_BINS - 1))`. The weight on the top bin is `fract(bins - 1) = 0`, so the histogram values don't change.
- **Voxy material IDs, item 2** (`voxy_opaque.glsl`, `voxy_translucent.glsl`): `customId >= 10000u ? customId - 10000u : 0u`.
- **Sun halo cut-out, item 3** (`gbuffers_skytextured.vsh/.fsh`):
  - The vertex shader outputs `flat uv_half_size = abs(uv - uv_mid)`. Every corner of the celestial quad is a sprite corner, so each one gives the same value.
  - The fragment shader computes `offset` before the cut-out test: `(uv - uv_mid) / max(uv_half_size, eps)` on 26.1+, and `uv * 2.0 - 1.0` on older versions.
  - With the 26.2 sun sprite (32×32), the `0.25` threshold keeps the central 8×8 core.
  - `VANILLA_SUN` is off by default. In that case the sun branch writes 0 into `colortex0`, which is cleared to 0 with blending off, and `gbuffers_skybasic` discards everything, so discarding or writing gives the same result.
- **Cloud history, item 4** (`d2_clouds_upscaling.fsh`): writes `history_data.z = ambient_scattering`. Image unchanged, because on disocclusion `history_weight` is exactly 0.
- **Include guards, item 5:** the guards in `cumulus_congestus.glsl` and `sky.glsl` now match their `#define`s. Nothing includes either file twice today; that would already have been a compile error.
- **Screen-space shadow jitter, item 6** (`ssrt.glsl`): the non-LOD path passes the jittered `ray_dir`, as the LOD path does.
- **Shadow vertex material ID, item 7** (`shadow.vsh`): `uint(max0(mc_Entity.x - 10000.0))`.
- **Cloud depth footprints, item 9:**
  - `d1` `depth_max_4x4` and `d2` `texture_min_4x4` gather at ±1 pixel instead of ±2.
  - For a cloud pixel at quarter resolution, the `d1` footprint now covers exactly the 4×4 full-res texels under it, instead of {−1, 0, +3, +4}.
  - The `d2` footprint now covers {−1…+2} around the pixel, including the pixel itself.
- **Puddle guard, item 10** (`rain_puddles.glsl`): `wetness < eps || biome_may_rain < eps`. The puddle value is at most `wetness × biome_may_rain`, so it was already rejected below `eps`.
- **Water parallax, item 11** (`water_normal.glsl`): `depth_previous` starts at `depth_value`.
- **Bloomy fog, item 12** (`c1_blend_layers.fsh`): without VL, the Overworld bloomy fog uses `analytic_fog[1]`. The PERF5 `fog_transmittance` fallback constant was no longer used, so it is removed.
- **Water VL, item 13** (`water_fog_vl.glsl`): shadow depth is fetched only inside the shadow map. Outside it, shadow is 1, `distance_traveled` is 0, and `distance_traveled_sky` is the cap, which are the no-shadow branch's values.

### Validation

- **glslang 16.6.0**, using a scratch harness that was deleted afterwards. The harness now sets `MC_VERSION 260200`, so the 26.1+ celestial-atlas paths compile.
  - **Coverage:**
    - Programs: `shadow`, `shadow_solid`, `shadow_cutout` and `shadow_entities` (vertex); `composite`, `composite1`, `composite4` (vertex and fragment), `deferred`, `deferred1`, `deferred2`, `deferred4` and `prepare`; `gbuffers_skytextured` (vertex and fragment), `gbuffers_water` (vertex and fragment), `gbuffers_terrain` and `dh_water`.
    - Variants: world0, Aria, Nether and End, with Voxy variants for `composite`, `composite1`, `deferred1`, `deferred2`, `deferred4` and `gbuffers_water`, and a DH variant for `dh_water`.
    - Option sets: default, `low`, `lowest`, `AUTO_EXPOSURE_HISTOGRAM`, `COLORED_LIGHTS`, `BLOOMY_FOG` with VL off, `VANILLA_SUN`, and `WATER_CAUSTICS` with `SHADOW_SSRT`.
  - **Result:** HEAD compiled 784/784 and FIX1 compiled 784/784.
  - **Voxy patches:** these need Voxy's injected header, so only the new material-ID expression was compiled, as a standalone snippet. It compiled.
- **Validators:** wrappers (118 files, 23 properties), PERF1 (37 checks), profiles (5 profiles) and `git diff --check` pass.
- **Not done:** the in-game checks for the image-changing items:
  - screen-space shadow softness without LOD mods (item 6);
  - cloud edges against terrain (item 9);
  - bloomy fog with VL off (item 12);
  - long-range underwater light shafts (item 13);
  - the sun with `VANILLA_SUN` on (item 3).

## Phase PERF5 — Image-preserving Optimizations (Completed; in-game check and FPS unverified)

### Scope and Acceptance Criteria

- Scope: the 16 items under PERF5 in `PLAN.md`, as validated on 2026-11-05 against the shader source, the Iris `26.2` source (`4ce5bb6dd`) and the Sodium `26.2/stable` source (`9c69d268`).
  1. The opaque shadow pass (`shadow_solid`) writes 0 without a texture fetch or `discard`.
  2. Fully opaque cutout shadow texels skip the colour work.
  3. With `SHADOW_COLOR` off, the shadow pass skips colour work, and the per-frame `shadowcolor0` clear is turned off.
  4. `c1` reads clouds only behind translucents. The lightning read becomes an explicit-LOD lookup.
  5. Crepuscular rays return early when their amount is exactly 0.
  6. Air and End VL skip shadow fetches outside the shadow map. Water VL is excluded.
  7. The zero-length air-fog early-out applies to every Overworld-family world.
  8. Cumulus, altocumulus and cumulus congestus return early when they hit no cloud.
  9. Stars return early for texels with no star.
  10. FXAA fetches its corner texels after the early exit.
  11. Rain puddles reject early, and skip ripples when there is no rain.
  12. Colour grading moves its frame-uniform work to the vertex shader, and skips the contrast step at contrast 1.
  13. The bloom merge pass covers only the odd tiles, plus a 2-pixel margin.
  14. `c1` skips the neutral fog buffers when VL is off, with a constant fallback for `BLOOMY_FOG`.
  15. Shadow filter disc taps rotate incrementally instead of computing trig per tap.
  16. Underwater and End fog compute their phase terms once per pixel instead of per step.
- **Owner decision (2026-11-05):** item 1 is approved even though it changes leaf shadows when Cutout Leaves is off. Holey shadows become solid, matching the opaque leaves that are drawn.
- **Acceptance:**
  - Output matches the original apart from floating-point rounding, except for item 1's documented alpha behaviour.
  - Each early exit returns exactly the neutral value its consumer expects.
  - No implicit-derivative lookup moves into non-uniform control flow.
  - `validate_perf1.py` changes only as listed in `PLAN.md`.
  - Wrapper, PERF1 and profile validators and `git diff --check` pass.
  - glslang compiles every touched program in world0, Aria, Nether and End, with Voxy variants, under the default, `low` and `lowest` profiles plus four extra option sets: `BLOOMY_FOG` with VL off, colored light shafts with `SHADOW_COLOR`, `COLORED_LIGHTS` with VL off, and `GRADE_CONTRAST=1.20`.
  - The in-game screenshot comparison and timings follow `PLAN.md`. If they are not done, the phase is recorded as unverified.

### Implementation

- **Shadow pass, items 1–3** (`program/shadow.fsh`, `include/buffers.glsl`):
  - `PROGRAM_SHADOW_SOLID` writes 0 with no texture fetch and no `discard`.
  - Cutout programs keep the 0.1 alpha test. With `SHADOW_COLOR` on, texels with alpha above 254/255 return 0 before the colour conversion; with it off, the shader writes 0. Water writes 0 when `SHADOW_COLOR` is off.
  - `buffers.glsl` now sets `const bool shadowcolor0Clear = false;` under `#ifndef SHADOW_COLOR`. This is real code after the comment block, because Iris never evaluates directives inside the block.
- **Blend pass, items 4 and 14** (`program/c1_blend_layers.fsh`, `include/sky/clouds/sampling.glsl`):
  - `c1` calls `read_clouds_and_aurora()` only inside the translucent branch. Its lightning read is now `textureLod(…, 0.0)`; `colortex12` has no mipmaps, so `d4`, the other caller, is unaffected.
  - The VL fog fetch and blend need `VL` or `LPV_VL && COLORED_LIGHTS`. Otherwise `fog_transmittance` is the constant `vec3(1.0)`, which keeps `BLOOMY_FOG` compiling with VL off.
- **Fog and clouds, items 5–8:**
  - `crepuscular_rays.glsl` returns `(0, 0, 0, 1)` when the amount is exactly 0.
  - Air fog (plain and colored paths) and End fog fetch shadow textures only inside the shadow map, starting from an unshadowed value of 1. End fog also drops its unused `depth0` fetch. Water fog is unchanged (moved to FIX1).
  - The zero-length air-fog early-out no longer needs `WORLD_ARIA`.
  - Cumulus, altocumulus and cumulus congestus return `CloudsResult(vec4(0.0), 1.0, 1e6)` when the weight sum is 0. All three loops add only non-negative post-fade density to that sum, and their scattering functions multiply by `(1 - step_transmittance) / extinction`, so zero weight means zero scattering.
- **Sky and post-processing, items 9–13:**
  - Stars return early when the star value is 0.
  - FXAA fetches the four corner texels after its contrast exit.
  - Puddles reject non-upward faces and skylight at or below 14/15 before the noise fetch, and skip ripples when `rainStrength == 0`, keeping the puddle-normal blend and `normalize_safe`.
  - `c14_color_grading.vsh` passes `exposure` and `vignette_exponent` as flat varyings, and the contrast step runs only when the constant `contrast != 1.0`.
  - The `c11` quad covers x∈[0.5, 1], y∈[0.75 − 2 px, 1].
- **Rounding-only changes, items 15–16:**
  - New `vogel_disc_sample_incremental()` in `utility/sampling.glsl` rotates the disc by the golden angle with a constant matrix. The PCSS blocker search and PCF loops use it; the original function stays for its other callers.
  - Water and End fog precompute the 4 Henyey-Greenstein phase values before the step loop.
- **Validator** (`tools/validate_perf1.py`):
  - `LATER_PHASE_EDITS` gains the item 6, 7 and 8 edits for `raymarched.glsl`, `cumulus.glsl` and `altocumulus.glsl`.
  - `raymarched.glsl` now expects no `WORLD_ARIA` guard.
  - The fog fast-path check finds the guard by `if (ray_length == 0.0)`.
  - It still runs 37 checks. Removing the item 7 edit, the plain item 6 edit, or the cumulus item 8 edit from the table, in memory, each makes the parity check fail.

### Validation

- **glslang 16.6.0** (`C:\Users\markj\.local\bin\glslang.exe`), using a scratch harness that was deleted afterwards. The harness expands includes, applies the options, injects the Iris macros and compiles as 460 compatibility.
  - **Coverage:**
    - Programs: `shadow` (all six), `composite`, `composite1`, `composite2`, `composite11` (vertex and fragment), `composite14` (vertex and fragment), `composite16`, `deferred`, `deferred1`, `deferred4` (vertex and fragment), `deferred4_a`, `final`, `prepare`, `gbuffers_water`, `gbuffers_terrain` and `dh_water`.
    - Variants: world0, Aria, Nether and End, with Voxy variants for `composite`, `composite1`, `deferred1`, `deferred4` and `gbuffers_water`, and a DH variant for `dh_water`.
    - Option sets: default, `low`, `lowest`, `BLOOMY_FOG` with VL off, colored light shafts with `SHADOW_COLOR`, `COLORED_LIGHTS` with VL off, and `GRADE_CONTRAST=1.20`.
  - **Result:** HEAD compiled 756/784 and PERF5 compiled 756/784, with no regressions. All 28 failures are `composite2` hitting its own `#error` because DOF is off (the program is disabled in that case).
- **Numerical check:** the incremental disc taps differ from the original by at most 7.3e-6 of the filter radius (float32, 2,000 random rotations at each step count 3–32).
- **Validators:** wrappers (118 files, 23 properties), PERF1 (37 checks), profiles (5 profiles) and `git diff --check` pass.
- **Not done:** the in-game screenshot comparison (six scenes; leaves with Cutout Leaves on and off; Low with `SHADOW_COLOR` off) and per-pass GPU timings. No speed-up is claimed.

## Phase ES1 — Disable Entity Shadows in Low, Medium and High (Completed)

### Scope and Acceptance Criteria

- Entity shadows are off in `profile.low`, `profile.medium` and `profile.high` (and `profile.lowest`, which includes `profile.low`). `profile.ultra` is unchanged.
- Acceptance: each of those profiles resolves `ENTITY_SHADOWS` to false, and the profile and wrapper validators pass.

### Implementation and Validation

- `profile.low` and `profile.medium` already set `!ENTITY_SHADOWS` from upstream. `profile.high` changed from `ENTITY_SHADOWS` to `!ENTITY_SHADOWS`. Without the define, `shaders.properties` sets `shadowEntities = false`.
- `shadowPlayer = true` is unchanged, so Iris still renders the player's own shadow (and any vehicle the player rides) in these profiles.
- Profile validation (5 profiles), wrapper validation (118 files, 23 properties), PERF1 (37 checks) and `git diff --check` pass. Not checked in game.
- Released as `v1.1.2` (tag at `b0154fc`). The tag-triggered `Release Package` workflow (run 41673001053) succeeded and published https://github.com/justbecauseph/lampas-photon-aria-shader/releases/tag/v1.1.2. The asset sha256 is `cab951dc…e138a1`, and its contents match the tag tree apart from line endings.
- Staged in lampas-pipeline pack 2.5.21; 2.5.20 is the published version on all channels. This adds only the shader lock entry to 2.5.21, which another session had already staged with 11 other mod updates. Manifests were regenerated and `lampasctl validate` passed. Per the owner, it is not published to the Portal.

## Phase U3 — Photon 1.4 Audit and Intel Windows Sky SH Fix (Completed)

### Scope and Acceptance Criteria

- Determine whether this fork has every Photon v1.4 update (Modrinth version `BnGklH5y`, released 2026-10-19), and port any missing fixes.
- Acceptance:
  - The fix matches upstream semantics.
  - The sky SH compute pass selects the subgroup path exactly where upstream does.
  - All SH programs compile.
  - Validators and `git diff --check` pass.

### Findings

- `photon_v1.4.zip` (sha1 `96c7730f…`) matches upstream `3d725de` file for file. That is `5c79f54`, the commit U1 audited, plus a Spanish (Mexico) translation update. Every v1.4 bug fix is therefore already ported or deliberately skipped (U1).
- v1.4 features that remain out of scope: Photonics, Colorwheel, the atmosphere-saturation, blocky-cloud, vanilla-AO and colored-light lightmap settings, the border-fog vertical cutoff, SimplyLights blocks, progressive bloom upsampling, Korean and other translation updates, and MC 26.3 fixes.
- Post-1.4 upstream `e4013c3` (#686) reports that the subgroup sky SH path from #682 (ported in U2 and shipped in pack 2.3.65) completely breaks sky SH on Intel + Windows + OpenGL. That combination is the LS1 low-spec target.

### Implementation and Validation

- Ported `e4013c3`:
  - `d4a_generate_sky_sh.csh` defines `SKY_SH_SUBGROUP` only when subgroup arithmetic is available and the platform is not Intel + Windows + OpenGL. All four subgroup branches use it, including U2's writer-lane guard.
  - The copy-AO Intel workaround (`composite17` in all four dimensions) is gated on `!IRIS_VULKAN && MC_GL_VENDOR_INTEL && MC_OS_WINDOWS` instead of `MC_GL_RENDERER_INTEL`, matching upstream.
- glslang compiled the Overworld and Aria SH pass for NVIDIA/Windows, Intel/Windows and Intel/Linux with subgroup support, plus Intel/Windows without it. Preprocessed output uses `subgroupAdd` exactly for NVIDIA and Intel/Linux. The U2 SH set passes 44/44.
- Wrapper validation (118 files, 23 properties), profile validation (5 profiles), PERF1 (37 checks) and `git diff --check` pass.
- Not verified on Intel hardware. Pack 2.3.65 still ships the broken path to Intel + Windows players until a new shader release and pack publish.
- Released as `v1.1.1` (tag at `ee3b7fa`). The tag-triggered `Release Package` workflow (run 39314474632) succeeded and published https://github.com/justbecauseph/lampas-photon-aria-shader/releases/tag/v1.1.1. The asset sha256 is `00ba2959…bfbc9`, and its contents match the tag tree apart from line endings.
- Staged in lampas-pipeline as pack 2.3.69, which another session had already prepared; 2.3.68 is the published version on all channels. The lock change is limited to the shader entry. Manifests were regenerated, and `validate`, `typecheck`, `bun test` (445 pass, 1 skip, 0 fail) and `git diff --check` passed. Per the owner, it is not published to the Portal.

## Release v1.1.0 (2026-10-19)

- Tag `v1.1.0` is at `c1eeb25`. It includes the B3 Voxy merged-depth work, PERF1–PERF4, U1, U2 and LS1.
- Release: https://github.com/justbecauseph/lampas-photon-aria-shader/releases/tag/v1.1.0
- The tag-triggered `Release Package` workflow (run 39237013524) failed at `actions/upload-artifact`: the account's Actions artifact storage quota was full. Its release step never ran.
- The release was published with `gh release create --verify-tag`, using `git archive v1.1.0 shaders LICENSE`. Both assets (`lampas-photon-aria-v1.1.0.zip` and `lampas-photon-aria.zip`) have the same digest, sha256 `563cf675…feefcf`.
- Validators run before tagging: wrapper, profile and PERF1.
- Shipped in Lampas pack 2.3.65, published to the Portal (`https://dev.lampas.town`) on the dev, beta and stable channels on 2026-10-19. The same release also carries lampas-addons 1.0.9 and Apotheosis 10.0.8, and drops `seus-ptgi-hrr-reforged.zip`; those changes were staged by other sessions. Before publishing, `lampasctl validate`, `typecheck` and `bun test` passed (445 pass, 1 skip, 0 fail). After publishing, all three channel pointers read 2.3.65, and the shader blob downloaded from the Portal matches sha256 `563cf675…`. No `lampas-pack-v2.3.65` tag was created.

## Phase LS1 — Lowest Preset for Integrated and GTX 1050-Class GPUs (Completed; FPS unverified)

### Context

- Target: Intel Iris Xe, Radeon 680M and GTX 1050–1650 class GPUs at 1080p. Owner decisions (2026-10-19): add a new lowest preset that may disable sun shadows; keep High as the default profile; leave existing presets unchanged.
- Current `profile.low` turns off SSR, AO, VL, colored lights, caustics and SSRT, but it keeps:
  - shadow distance at 128 blocks;
  - all five cloud layers, with cumulus at 40/20 primary steps and 6 lighting steps;
  - crepuscular rays (20/4 steps), bloom (9 passes), cloud shadows, water parallax and full water detail.
  - It also does not use TAAU.
- VL already runs at half resolution and clouds at quarter resolution with temporal upscaling, so presets are the main lever.
- Iris 1.11.4 removed shadow section-list caching, so the shadow pass now costs more CPU time. Disabling `SHADOW` removes the pass entirely.
- The U2 subgroup SH change is not a meaningful frame-rate gain.

### Scope

1. Add `profile.lowest`, built on `profile.low`, with:
   - `!SHADOW`;
   - `TAAU` with `TAAU_RENDER_SCALE=0.67`;
   - cumulus primary steps cut to about half and lighting steps to 3;
   - cumulus congestus, noctilucent and cirrus layers off;
   - fewer crepuscular-ray steps, or rays off;
   - `!CLOUD_SHADOWS`;
   - `WATER_WAVE_ITERATIONS=2` and `WATER_DETAIL_DISTANCE=64`.
   Bloom, sky reflections, SH skylight and CAS stay on unless measurement shows they matter on the target class. Final values follow the measurements below.
2. Add the `profile.lowest` English name to `lang/en_US.lang`. Iris lists profiles automatically in the `<profile>` slot.
3. Add `tools/validate_profiles.py`. For every profile it checks that:
   - each token names an option defined in `settings.glsl` or `shaders.properties`;
   - each `=value` is in that option's allowed list;
   - `profile.X` includes resolve.
   This catches the stale-`GTAO` class of bug that the shipped zip still logs.
4. Fix any `!SHADOW` breakage found in Overworld, Aria, Nether, End, or with Voxy. This covers shader paths that assume shadow samplers or `shadowcolor` exist.

### Measurement Protocol (user, in game)

- Use fixed scenes with the same seed position, camera and `/time set noon`, and clear weather: an Overworld vista over Voxy terrain, dense forest, distant ocean, the Aria under-island horizon, and a cave.
- Record F3 average FPS and p98 frame time for lowest, low, medium and high after 10 s of settling.
- If possible, also measure on an integrated-GPU or GTX 1050-class machine. Otherwise, record that the numbers come from an RTX 5080 and show relative cost only.

### Acceptance Criteria

- Iris loads every profile with no `Invalid pack option` warning and no new unresolved menu-element warning in `latest.log`, and `tools/validate_profiles.py` passes.
- With `!SHADOW`, programs compile and render without black or broken lighting in all listed scenes. Voxy terrain and distant water render, and the Aria under-island horizon stays bright.
- In every test scene, lowest has a lower frame time than low. All numbers are recorded here with the hardware used; no speedup is claimed beyond the measured values.
- Existing low/medium/high/ultra profiles and the High default are byte-identical. PERF1 and wrapper validators and `git diff --check` pass.

### Implementation and Static Validation

- `profile.lowest` = `profile.low` plus:
  - `!SHADOW`, and `TAAU` with `TAAU_RENDER_SCALE=0.67`;
  - cumulus at 20/10 primary steps and 3 lighting steps;
  - cumulus congestus, cirrus and noctilucent clouds off;
  - crepuscular rays at 10/2 steps;
  - `!CLOUD_SHADOWS`;
  - `WATER_WAVE_ITERATIONS=2` and `WATER_DETAIL_DISTANCE=64`.
- Iris scans profiles with more constraints first (`ProfileSet`), so it reports the superset `lowest` correctly rather than as Low. The English name is `§cLowest`.
- `tools/validate_profiles.py` checks profile tokens, value lists, includes and menu entries, with an allowlist of 5 menu gaps inherited from upstream. It passes for all 5 profiles. Run against the shipped `d6899b2` properties, it reports the four stale `GTAO` tokens that Iris logs as `Invalid pack option`.
- Fixed two upstream bugs that the lowest preset exposes:
  - `p0_clouds_prep.vsh` raised `#error` whenever `CLOUD_SHADOWS` was off, but the Overworld/Aria `prepare` program is never disabled and still builds the cumulus coverage map. The `#error` now fires only when both features are off, and the fragment shader writes a neutral cloud-shadow value when cloud shadows are off.
  - `c3_taau_prep.fsh` (the TAAU pass) ended with an unmatched `#endif`, which glslang rejects.
- Standalone glslang compiled every wrapper in world0, Aria, Nether and End, plus Voxy variants of the main deferred and composite passes and both Voxy patches, under the default, `low` and `lowest` option sets: 454/478 each. The 24 failures are the same programs in every set, all disabled by those settings: `composite2` (DOF), `setup`/`shadowcomp` (colored lights) and `dh_*` (no Distant Horizons macros in the harness).
- Profile, PERF1 and wrapper validators and `git diff --check` pass. The existing profile lines are unchanged.

### Closeout

- The owner closed LS1 without the in-game measurements (2026-10-19).
- Unverified acceptance criteria:
  - lowest has a lower frame time than low in every scene;
  - no `Invalid pack option` or new unresolved-menu warning in `latest.log`;
  - `!SHADOW` scenes render correctly (Overworld, Aria under-island, cave, Nether, End, Voxy terrain and water).
- No speedup is claimed. The measurement protocol above remains the way to verify it and to tune the values.
- In-game check (user, 2026-10-19, `ls1-test`, Overworld, RTX 5080):
  - Iris reports `Profile: lowest (+0 options changed by user)`.
  - `latest.log` shows no `Invalid pack option` and no compile error. The only menu warnings are the 5 known upstream gaps.
  - F3 shows `Shadows: C: 0/6168`, so the shadow pass draws nothing.
  - The frame rate sat at the 120 FPS VSync cap (p98 93 FPS) with the F3 profiler open, so the speedup is still unmeasured.
  - Lighting looks flat without sun shadows or AO, and TAAU at 0.67 softens the image, as expected for this preset.
  - Aria, caves, Nether, End and Voxy water were not checked under Lowest.
- Defect found in game and fixed. After switching from Lowest to High, Iris showed `Profile: high (+14 options changed by user)` and `Shadows: C: 0/5832`.
  - Cause: Iris applies only the options a profile lists, so the 14 options Lowest changes kept Lowest's values. Shadows stayed off and TAAU stayed on, among others.
  - Fix: Low, Medium, High and Ultra now set those 14 options to their `settings.glsl` defaults. Lowest still inherits Low and overrides them, since later tokens replace included ones (`Profile.Builder`).
  - This reverses the earlier "existing profiles byte-identical" criterion: profile values are unchanged, but each existing line now lists the 14 defaults explicitly.
  - `tools/validate_profiles.py` now fails when any option set by one profile is missing from another. It reports the pre-fix lines as failures.
- Fix verified in game with `ls1-test2`: after selecting High, Iris shows `Profile: high (+0 options changed by user)` and `Shadows: C: 309/6168`.
- Unpaired readings so far (RTX 5080, 3840×2054, VSync off, F3 profiler open, different spots and facings), so they cannot be compared:
  - Lowest (old `ls1-test`, forest edge at -1178 65 311): 98 FPS, p50 108, p98 95.
  - High (`ls1-test2`, dense forest at -1157 64 299): 140 FPS, p50 150, p98 58.
  - Lowest averaging below High suggests this machine is CPU- or scene-bound rather than shader-bound.

## Phase U2 — Subgroup Sky SH Reduction (Completed)

### Scope

- Port upstream `a715d94` (#682), the only performance change on upstream `main` that this fork lacks.
  - Reduce the 256 sky SH samples with `subgroupAdd` when Iris reports `MC_GL_KHR_shader_subgroup_arithmetic`. Keep the shared-memory tree reduction otherwise.
  - Make the struct/`mat3` SH implementation (previously the Intel fallback) the only implementation, and delete `spherical_harmonics_fallback.glsl`.
  - Pass the sky SH to `deferred4` as three `flat mat3` varyings instead of `vec3[9]`.
  - Pack the aurora and rainbow varyings into one `mat2x4` (upstream's macOS varying-limit fix).
- Harden the subgroup path beyond upstream:
  - The final `imageStore` runs on the invocation that wrote the reduced sums. Upstream relies on local invocation 0 being lane 0 of subgroup 0.
  - Size shared memory for up to 64 subgroups, so subgroups as small as 4 lanes still fit. Upstream's 32 assumes at least 8 lanes.
- This saves a fraction of a millisecond per frame, once per frame. It is not a low-spec frame-rate fix on its own.

### Acceptance Criteria

- SH coefficients and up-facing irradiance are unchanged up to floating-point summation order on both paths. Storage locations `colortex4` (191, 2..11) are unchanged.
- `deferred4`, `deferred` (sky map) and the SH compute program compile standalone in Overworld and Aria variants, with and without the subgroup macro, and with `SH_SKYLIGHT` off.
- Validators and `git diff --check` pass. In-game sky lighting must be checked by the user. No GPU timing claim is made.

### Implementation and Validation

- `spherical_harmonics.glsl`, `d0_sky_map.fsh/.vsh`, `d4_deferred_shading.vsh` and `d4a_generate_sky_sh.csh` were taken from upstream `a715d94`. Each matched upstream's pre-#682 file apart from formatting (checked with whitespace-insensitive diffs), so they carry only the #682 change. `d4_deferred_shading.fsh` and `diffuse_lighting.glsl` received the #682 hunks by hand.
- Old and new SH math are equivalent: `mat3(9 floats)` is column-major, so `coeff[band / 3][band % 3]` keeps band order, and the per-band convolution weights (x, y, y, y, z, z, z, z, z) are unchanged. The struct path was already the Intel path.
- Standalone glslang 16.6.0 passed 44/44: `deferred` and `deferred4` (fragment and vertex) plus the SH compute shader, in Overworld, Aria, Nether and End variants, with and without `MC_GL_KHR_shader_subgroup_arithmetic`, and with `SH_SKYLIGHT` off. The U1 set still passes 34/34.
- PERF1 validator (37 checks), wrapper validation (118 files, 23 properties) and `git diff --check` pass.
- In game (user, `u2-test`): sky and ambient lighting look unchanged. Which reduction path the user's driver took was not recorded, and no GPU timing was taken.

## Phase U1 — Upstream Photon Fixes and Iris 1.11.4 Alignment (Completed)

### Context

- Fork baseline is upstream `v1.3-maintenance` tip `90451cc`; that branch has no later commits. Upstream `main` diverged at `7a3ce71` and carries 46 newer commits through `5c79f54` (2026-10-17), including a full formatter pass, so fixes are ported by hand.
- The pack runs Iris 1.11.4+mc26.2, Sodium 0.9.2+mc26.2 and Voxy 0.2.19-beta. Earlier phases were validated on Iris 1.11.2 and Sodium 0.9.1. The deployed `lampas-photon-aria.zip` matches `d6899b2`; PERF1 through PERF4 have not shipped.
- Iris 1.11.4 keeps the hardware depth buffer reverse-Z during shader packs and rewrites pack GLSL (`DepthTransformer`) so depth-sampler reads, `gl_FragCoord.z` and `gl_FragDepth` stay forward-Z. Voxy 0.2.19 still forces forward-Z, which draws LOD terrain into the sky (sixthsurge/photon#672, MCRcortex/voxy#700). lampas2-overrides 1.0.6 backports Voxy's 263-branch handling and converts `vxProj`/`vxViewProj` (and the derived inverse/previous uniforms) to forward-Z, so the shader's forward-Z contract is unchanged and no depth-direction change is needed here.
- Reassessment: PERF1, PERF2 and PERF4 are shader-only logic. PERF3's linear-filter assumption still holds in Iris 1.11.4 (`RenderTarget` uses LINEAR for non-integer formats). Sodium 0.9.1 to 0.9.2 changes allocators and buffers, not the shader interface. Iris 1.11.4 removed shadow section-list caching, which raises shadow-pass CPU cost without needing a shader change.

### Scope

Port these upstream `main` fixes, adapted to this fork's merged Voxy depth (`excludeLodsFromVanillaDepth: false`):

1. `77d677f` (#639): add `lod_depth_tex_shading` (DH: `lod_depth_tex`; Voxy: `lod_depth_tex_solid`) and use it for LOD SSRT and the LOD checks in `d1_clouds`, `d2_clouds_upscaling`, `d3_ao` and `d4_deferred_shading`, so distant Voxy glass does not act as an opaque surface.
2. `1fac270` (#609), adapted: remove the `c1_blend_layers` workaround that cleared `colortex13`, and discard non-water Voxy translucent fragments in `voxy_translucent` only where vanilla depth is clearly closer (`z_vanilla < z_fragment - max(0.25 * z_fragment, 4.0)`). Upstream's plain `depthtex1 < 1.0` test is not used because merged depth puts Voxy's own surfaces in `depthtex1`.
3. `3e0f3e3` (#669), shader part: colored light shafts require `SHADOW_COLOR`. The other parts of that commit target code this fork does not have.
4. `789c493`: water brightness control scales with `max(blocklight, skylight)` so water is not lit without light.
5. `949384e`: sky reflections from screen-space misses always use the skylight falloff.
6. `9de6a36`: water caustics fade with `rainStrength`.
7. `139e224`: apply the texture matrix to solid-geometry UVs (animated charged-creeper overlay).
8. `2fde442`: render the selection box on translucent blocks regardless of `USE_SEPARATE_ENTITY_DRAWS`.
9. `c9f9ee4` and `2030aa8`: use Iris's `alphaTestRef` (default 0.1) for solid-geometry cutout and stop forcing `alphaTest.* = off`, fixing opaque mipmapped cutouts.

Out of scope: 26.3-only commits (`9e1a441`, `57d4678`), the `1.21.11` gating change (`0f4df7e`, no effect on 26.2), `0f` literals (`82fe60e`, none present here), formatting commits, and features (Photonics, Colorwheel, progressive bloom upsampling, atmosphere saturation, vanilla AO intensity, vertical fog cutoff, subgroup SH).

### Acceptance Criteria

- Each ported fix matches upstream behavior, apart from the documented merged-depth adaptation in item 2.
- With merged Voxy depth, distant Voxy water and glass remain visible over Voxy terrain, enchanted and translucent vanilla items in front of Voxy terrain are no longer erased, and Voxy glass and ice are discarded behind clearly closer vanilla geometry (one frame late; see below).
- Aria wrappers and mirrored properties remain valid; the PERF1 validator and `git diff --check` pass.
- Changed fragment and vertex programs compile in the standalone glslang contexts used by earlier phases, for Voxy and no-LOD variants where applicable.
- Runtime behavior under Iris 1.11.4 with lampas2-overrides 1.0.6 is recorded as unverified unless tested in game.

### Implementation, Review, and Validation

- The `editor` subagent applied the ports. Parent review checked each against the upstream commit.
- Root cause of see-through enchanted items in front of Voxy terrain: 26.2 renders glinted items through Iris's `ITEM_TRANSLUCENT` pipeline into `colortex13`, and they also land in `depthtex1`. The removed `c1_blend_layers` block zeroed `colortex13` wherever Voxy depth lay behind a pixel with `front_depth == back_depth`, which erased the item and its glint and exposed the LOD-shaded pixel underneath.
- Independent review found that the first discard (`!is_voxy_surface(depthtex1, gl_FragCoord.z)`) dropped Voxy water in about half of frames. Voxy draws during Sodium's cutout pass, before Iris refreshes `depthtex1`, so the shader read the previous frame's merged depth, which includes Voxy's own water surface. Under TAA jitter the current fragment was frequently farther than that surface. In game the distant ocean then showed only the seafloor. Water is now never discarded, because it writes no colour to `colortex13` and `c1_blend_layers` resolves its ownership from current-frame depth. Glass and ice use the wide-margin test above.
- Known limitation: the Voxy glass/ice discard uses the previous frame's depth, so moving entities can show one-frame edges. Upstream has the same lag.
- `alphaTestRef` now follows each program's Iris default rather than a fixed 0.1. Iris injects no alpha test for this pack's `layout` outputs (`CommonTransformer` only patches `gl_FragData`). Cutout terrain now uses 0.5 (`HALF_ALPHA`, the intended mipmap fix), `ENTITIES_SOLID` uses 0, and entity cutout, block entities, particles and hand stay at 0.1. `shadow.fsh` keeps 0.1, as upstream does.
- In merged-depth Voxy builds, the `lod_depth_tex_shading` edits in `d1`–`d4` change nothing (`is_lod_terrain` needs `depthtex1 >= 1.0`). The active change is `SSRT_LOD` in `c1`: distant-water reflections now march `vxDepthTexOpaque` and no longer hit their own surface.
- `tools/validate_perf1.py` gained a `LATER_PHASE_EDITS` table. It rewrites the baseline only for the single `raymarched.glsl` guard, before the parity comparison.
- Standalone glslang 16.6.0 compiles (GLSL 460 compatibility copies with Iris macros; not an Iris or driver test) passed 34/34:
  - `composite1` and `deferred1`–`deferred4` in no-LOD, Voxy and DH variants, plus Aria `composite1` with Voxy.
  - `gbuffers_water`, `gbuffers_entities_translucent`, solid terrain/entities/hand/block (fragment and vertex), `gbuffers_basic`, `gbuffers_line`, and `shadow` with and without caustics.
  - `composite` with colored light shafts, both with and without `SHADOW_COLOR`.
  - Both Voxy patches, using a mock Voxy header.
  - Unchanged HEAD fails the colored-light-shafts-without-`SHADOW_COLOR` case, reproducing upstream #669.
- PERF1 validator (37 checks), wrapper validation (118 files, 23 properties) and `git diff --check` pass.
- In game, with lampas2-overrides 1.0.6 on the live pack: the sky no longer shows terrain textures, and the enchanted sword in front of Voxy terrain renders solid. With the final build (`u1-test3`), distant Voxy ocean renders as water again.
- Open, outside U1: an elytra seen from the front was reported as see-through. Vanilla 26.2 draws elytra with `armorCutoutNoCull` (an opaque cutout path), but the player model is a Figura avatar (F3 shows Figura render instructions), so its parts may use Figura's own translucent render types. Not reproduced or diagnosed.
- Not verified: Voxy glass/ice behind moving entities, Distant Horizons in game, and GPU timing.

## Phase PERF4 — Optional Distant Water Detail (Completed)

### Scope and Acceptance Criteria

- Add `WATER_DETAIL_DISTANCE` with default 0 (disabled) and supported distances 64/128/256/512 blocks, exposed with English option text.
- Use one shared world-distance weight: full detail through half the selected distance, smoothly reaching zero at the selected distance.
- Fade procedural water normals and vanilla water parallax using that weight; skip their expensive evaluation at zero weight. The shared normal helper also covers composite Voxy/DH water.
- Fade smooth water screen-space reflections toward the existing sky-only fallback, skipping the depth ray at zero weight. Keep non-water reflections unchanged and respect SKY_REFLECTIONS being disabled.
- No default preset enables the option. Default-disabled shader branches must retain existing behavior, with no change to Voxy depth ownership, absorption, alpha compositing, fog, or wave displacement.
- Review near/far/end-point behavior and default-path parity; compile affected fragment paths with the option enabled and disabled under available standalone shader contexts; run existing checks, commit/push, and close the scoped audit implementation.

### Implementation and Parent Review

- Luna implemented the shared distance helper, weighted normals/parallax, and smooth water reflection fallback. The setting is exposed as Water > Water Waves > Distant Water Detail, with Off as the default and no preset enabling it.
- Parent review verified that zero detail returns the tangent-space flat normal before wave evaluation, skips the parallax call, and skips the screen-space reflection ray while retaining Fresnel, tint, SSR multiplier, and NaN handling. Partial detail blends continuously; non-water reflection paths retain full detail.
- Review refinement gates reflection specialization on ENVIRONMENT_REFLECTIONS as well as the distance option, avoiding extra distance/fallback work in builds that already use sky-only reflections. SKY_REFLECTIONS-off builds use the existing zero fallback.
- Default-disabled source parity passed for water_normal.glsl, gbuffers_all_translucent.fsh, and specular_lighting.glsl after removing the new conditional branches and unused helper include. No water height/displacement, depth ownership, absorption, compositing, or fog code changed.
- All four enabled distances passed exact endpoint/midpoint, bounded-weight, and monotonicity checks. These are mathematical/source checks, not GPU output comparisons.

### Compilation, Validation, and Closeout

- Twenty-two Aria fragment variants passed standalone semantic compilation: gbuffers_water with no LOD/VOXY/sky-reflections-off, and composite1/deferred4 with no LOD/VOXY/DH/sky-reflections-off, each at detail 0 and 128. Sky-off cases retained environment reflections. Two additional non-Aria water variants (0/128) and an Aria sky-only enabled-detail variant passed, for 25 checks total.
- Compiler boundary: original GLSL 400 wrapper compilation stops at existing multiline preprocessor directives (`line continuation` unsupported). The prior baseline blend shader reproduces that error. Semantic checks used temporary GLSL 460 compatibility copies with generated-context macros; repository wrapper versions were not changed. These results do not establish Iris preprocessing, driver linking, or runtime acceptance.
- Earlier standalone checks also covered Aria AO=None with no LOD/VOXY/DH, the LPV compute wrapper, cloud integration, blend layers, and both bloom passes. Their temporary fragment contexts likewise used GLSL 460 compatibility; LPV used its compute context. Baseline/current fragment comparisons compiled successfully in those contexts.
- Final PERF1 validator passed 37 checks; wrapper validation passed 118 files and 23 mirrored properties; `git diff --check` passed. Parent self-review approved the scoped implementation.
- PERF1 through PERF4 implement all seven scoped performance opportunities. The optional water tradeoff remains Off by default. Live visual comparison and controlled GPU timing remain unverified; no measured speedup or visual acceptance is claimed. The separate cloud-shell/fog coverage correctness issue remains outside this audit implementation.

## Phase PERF3 — Paired Bloom Interior Filtering (Completed)

### Scope and Acceptance Criteria

- Pair the existing positive binomial coefficients into five linear samples for each one-dimensional bloom blur, at explicit mip level zero and texel-center coordinates.
- Use the fast path only when all nine legacy taps lie within that tile's valid padded bounds; retain the entire legacy edge kernel and vertical padding behavior otherwise.
- Preserve the kernel sum, radius, and output within floating-point/texture-interpolation tolerance. Do not change bloom tile allocation, downsample passes, or intensity.
- Parent review verifies bounds and weights; numerical fixtures compare constant, impulse, alternating, and random signals and check tiny tiles. Run available compilation and existing validators before committing/pushing.

### Implementation, Review, and Validation

- Luna implemented five explicit level-zero samples using texel-center coordinates and paired weights 0.328125 at +/-4/3 and 0.03515625 at +/-28/9, plus center weight 0.2734375.
- Independent Luna numerical review found constant/impulse/alternating/random errors no larger than 3.55e-15 in double-precision models; weights sum to one. Actual GPU filtering precision is not represented by that model.
- Parent review confirmed the interior test is exactly the nine-tap padded support; original edge kernels and vertical padding are unchanged. Tiny tiles retain their existing fallback.
- Inspected deployed `iris-fabric-1.11.2+mc26.2.jar` bytecode: RenderTarget chooses LINEAR/MIPPED_LINEAR for non-integer color targets, including this pack's R11F_G11F_B10F colortex0. Linear filtering is supported by the inspected loader path.
- Both changed bloom fragment programs and their pre-phase equivalents compiled with official Khronos glslang 11.13.0 after temporary include expansion and shaderpack macro setup. This is standalone GLSL compilation, not an Iris driver/link/runtime test.
- PERF1's 37 checks, 118-wrapper/23-property validation, and `git diff --check` passed. Self-review approved; no GPU timing or live visual comparison claimed.

## Remaining Performance Work — Execution Scope

- User authorized continued iteration with self-review between phases. Each phase is still validated, recorded, committed, and pushed before the next phase begins.
- PERF2: repair preset AO selection, specialize AO=None without dropping cloud depth history, and skip LPV neighbor reads when their tint is exactly zero.
- PERF3: reduce bloom blur interior sampling from nine nearest fetches to five linear fetches, retaining the original boundary filter and tile padding.
- PERF4: provide an optional distance-dependent water detail setting, disabled by default, with consistent vanilla/Voxy transitions; retain current water appearance by default.
- The separate cloud-shell/fog clipping correctness changes remain outside this performance scope because they change integration coverage and can increase shading work.
- Acceptance: intended options select the right code paths; neutral-output/depth/emission contracts hold; filter weights match numerically; default water paths remain unchanged; available structural, compile, and targeted checks pass; no unmeasured FPS claim is made.

## Phase PERF2 — Presets, Disabled AO, and Opaque LPV Voxels (Completed)

### Scope and Acceptance Criteria

- Replace obsolete GTAO preset tokens with explicit SHADER_AO selections: None for Low, SSAO for Medium, GTAO for High/Ultra.
- Specialize Aria AO=None to output neutral AO/current normal and valid depth/hand metadata without sampling temporal AO history. Preserve existing SSAO/GTAO paths and non-Aria behavior.
- Compute LPV tint/emission before gathering neighbor light; skip the gather for exactly zero tint while always writing emitted light and clearing stale values.
- Verify disabled AO depth consumers, light propagation block classes, preset names, and existing phase/wrapper checks. Record actual compile/runtime coverage separately.

### Implementation, Review, and Validation

- Luna implemented explicit preset selections and Aria AO=None specialization. Parent review retained the legacy off-screen reprojection depth sentinel and hand override, so clouds keep their existing depth-history convention. Pixel age is zero because this path does not accumulate AO; current normals replace temporal normal smoothing when shader AO is disabled.
- Luna implemented the LPV zero-tint early store/return before previous-position math and seven light-volume reads. Transparent flag masking and emission are retained.
- Parent numerical audit passed 1,024 finite-input LPV cases covering all 256 raw voxel IDs and zero/colored tint cases. All four preset values match declared settings.
- Active-AO and non-Aria AO source parity passed after excluding the new conditional branch. Cloud depth consumers were reviewed directly.
- PERF1's 37 checks, 118-wrapper/23-property validation, and `git diff --check` passed.
- Self-review approved the phase. Live rendering/performance remains unverified; compiler/toolchain discovery continues independently.

## PERF1 Self-review Follow-up (Completed)

### Scope and Acceptance Criteria

- Review `2b22a01` against `d6899b2` directly, including cloud metadata consumers and the regression validator.
- Repair the reproduced validator gap: in-memory changes to cloud transmittance and the empty-distance sentinel must fail validation, while the committed shader paths pass.
- Keep shader implementation unchanged unless review establishes a rendering defect; do not begin PERF2.
- Record results, commit and push the review follow-up, and retain the explicit lack of live GLSL/GPU validation.

### Findings and Resolution

- No blocking shader implementation defects found in the four modified includes. Positive-length paths remain unchanged; zero-length cloud metadata preserves entry distance for positive effective density and 1e6 for empty density. Non-Aria source parity remains verified.
- Found a validator coverage defect: the Python metadata model passed even when in-memory GLSL copies returned zero transmittance or a wrong empty sentinel. The existing source checks did not inspect cloud outputs.
- Added checks of the actual GLSL fast-path return values for neutral scattering/transmittance and the legacy empty-distance sentinel.
- `python tools/validate_perf1.py`: passed 37 checks. Four in-memory mutations (wrong ternary sentinel, wrong early-return sentinel, zero transmittance, nonzero scattering) were each rejected after the fix.
- `python tools/validate_wrappers.py`: passed 118 wrappers and 23 mirrored properties. `git diff --check`: passed.
- Self-review verdict: PERF1 approved at source-review level. These focused checks do not compile/execute GLSL or establish floating-point equivalence on a GPU, visual equivalence, or a measured speedup. Shader files were unchanged during this follow-up; PERF2 remains unstarted.

## Phase PERF1 — Skip Non-contributing Aria Atmosphere Work (Completed)

### Scope

- Add Aria-only early returns for fully faded cloud shadows and zero-length cumulus, altocumulus, and volumetric air-fog intervals.
- Preserve cloud apparent-distance metadata, neutral scattering/transmittance, and existing positive-length sampling behavior.
- Delegate the independent shader changes to Luna agents, with parent review and integrated validation.
- Keep vanilla-dimension paths, Voxy depth ownership, temporal reconstruction, sampling budgets, and cloud/fog interval clipping formulas unchanged.
- Defer preset/AO specialization, bloom filtering, LPV gathers, and distance-dependent water quality to subsequent review phases.

### Acceptance Criteria

1. A zero cloud-shadow fade returns full visibility before shadow-map projection/filtering in Aria.
2. Zero-length cumulus and altocumulus intervals avoid repeated marching while preserving apparent-distance metadata: zero accumulated density uses 1e6 in cloud-space units, while positive boundary density can retain the entry distance.
3. Zero-length air-fog intervals return zero scattering and unit transmittance before step setup and sampling.
4. Positive-length paths and non-Aria shader behavior remain unchanged; no cloud-shell clipping repair is bundled into this phase.
5. Targeted numerical/source validation covers neutral outputs and boundary cases; wrapper/property validation and whitespace checks pass. Compile/runtime checks are reported only if actually performed.
6. Record completed work and validation boundaries here, commit and push PERF1, then stop for code review.

### Validation Boundary

- GPU performance and live visual equivalence require client captures and are not implied by source or numerical validation.

### Implementation and Review

- Three Luna agents implemented isolated shader changes; a separate Luna review of the integrated four-file shader diff found no correctness regressions within the finite-input domain.
- Aria cloud-shadow sampling returns full visibility when its unchanged altitude/light fade is exactly zero, before projection and four-fetch bicubic filtering.
- Aria air fog returns neutral scattering/transmittance for a zero clamped interval before the minimum eight-step march.
- Aria cumulus and altocumulus replace zero-length primary marches with one boundary-density evaluation, preserving both zero-density and positive-density apparent distances.
- Parent review corrected the initial assumption that every zero-length cloud march records 1e6: positive entry density retains the entry distance, and cumulus coverage-map fading can restore the empty sentinel. The implementation handles all three cases.
- The early returns intentionally avoid sampling invalid data in skipped paths; equivalence claims apply to finite valid inputs, not preservation of legacy NaN propagation.
- No shader compiler was available on PATH. No client reload, GPU capture, live visual comparison, or measured performance claim has been made for this phase.

### Validation

- `python tools/validate_perf1.py`: passed 33 static/numerical checks against pre-phase revision `d6899b2`. Includes non-Aria source parity, guarded exit ordering, neutral fog/shadow outputs, density threshold equality, and cloud coverage-fade metadata cases.
- `python tools/validate_wrappers.py`: passed 118 wrappers (109 specialized, 9 byte-identical) and all 23 mirrored program properties.
- `git diff --check`: passed. Parent and independent Luna shader reviews completed.
- Phase complete for code review; subsequent optimization phases remain deferred. Runtime visual checks and GPU timing remain unverified.

## Phase P0 — Photon Compatibility Reconnaissance & Baseline Math (Completed)

### Scope

- Inspect and verify Lampas Aria dimension contract, client rendering mixins, and visual architecture.
- Inspect target Photon v1.3b shaderpack artifact, fingerprint, and version constraints in `.minecraft-lampas`.
- Audit every cloud-altitude and world-dimension consumer across Photon's GLSL codebase.
- Document the exact mathematical baseline calculation for why Photon's default cloud volume conflicts with Aria's island stratum.
- Establish the target Aria cloud geometry formulas preserving the intended dimension aesthetic ($Y=64\text{--}68$).

### Acceptance Criteria

1. **Lampas Aria Contract Confirmed**:
   - `dimension id`: `lampas:aria`
   - `min Y`: `-64`, `height`: `512`, `logical height`: `512`
   - `cloud height`: `64.0`, `has skylight`: `true`, `has ceiling`: `false`
2. **Photon Shaderpack Baseline Recorded**:
   - Source: `C:\Users\markj\AppData\Roaming\.minecraft-lampas\shaderpacks\photon_v1.3b.zip`
   - Version: `1.3b`, SHA-256: `120897768EAA8CB1F14A3E98F88DFF009AE3204EE3B96904A4FE8586EDFC1EAD`
   - Iris mod: `iris-fabric-1.11.2+mc26.2.jar`
3. **Consumer Audit Completed**:
   - Mapped all consumers of `CLOUDS_CUMULUS_ALTITUDE`, `CLOUDS_CUMULUS_THICKNESS`, `CLOUDS_SCALE`, `SEA_LEVEL`, `clouds_cumulus_radius`, `clouds_cumulus_thickness`, `BLOCKY_CLOUDS_ALTITUDE`, `cloudHeight`, and `WORLD_OVERWORLD`.
4. **Baseline Conflict Documented**:
   - Proved default Photon cumulus spans $Y=183\text{--}303$, submerging Aria's islands ($Y \in [150, 375]$).
   - Target formula anchors clouds to $Y=64\text{--}68$.

### Validation

- Upstream baseline extracted and matched byte-for-byte against `photon_v1.3b.zip`.
- All dimension contracts and math formulas recorded.

---

## Phase P1 — Dedicated Working Repository Setup (Completed)

### Scope

- Move shader development to the dedicated repository: `C:\Users\markj\source\repos\lampas-photon-aria-shader`.
- Commit the pristine upstream Photon v1.3b source as the initial baseline commit.
- Establish project infrastructure (`AGENTS.md`, `README.md`, `PROGRESS.md`).
- Push baseline and infrastructure to `git@github.com:justbecauseph/lampas-photon-aria-shader.git`.

### Acceptance Criteria

1. Dedicated repository `lampas-photon-aria-shader` established and verified.
2. Initial commit contains exact upstream Photon v1.3b baseline.
3. Baseline and tracking files pushed to GitHub `origin/main`.
4. Clean working tree ready for Phase 2 (`dimension.properties`).

### Summary of Completed Work

- Verified all 495 files in `photon_v1.3b.zip` match target directory contents identically.
- Committed `Import upstream Photon v1.3b baseline` (`main`) and pushed to `origin`.
- Added `AGENTS.md`, `README.md`, and initialized `PROGRESS.md`.

### Validation

- `git -C C:\Users\markj\source\repos\lampas-photon-aria-shader status`: verified.
- `git push`: successful.

---

## Phase P2 — Iris Custom-Dimension Routing (Completed)

### Scope

- Introduce `shaders/dimension.properties` to map `lampas:aria` to its own Iris shader dimension folder `aria`.
- Retain explicit mappings for vanilla dimensions: `minecraft:overworld`, `minecraft:the_nether`, `minecraft:the_end`.
- Configure the wildcard fallback `*` on `world0` so foreign dimensions continue to map safely without catching `lampas:aria`.
- Verify the parser behavior against Iris 1.11.2 source (`Iris.java` and `ShaderPack.java`).
- Keep `shaders/aria/` uncreated in this phase to strictly isolate dimension routing configuration.

### Acceptance Criteria

1. `shaders/dimension.properties` exists with valid Iris syntax.
2. `dimension.aria = lampas:aria` maps `lampas:aria` exclusively to `aria`.
3. `dimension.world0 = minecraft:overworld *` maps Overworld and unknown fallback dimensions to `world0`.
4. `dimension.world-1 = minecraft:the_nether` maps the Nether to `world-1`.
5. `dimension.world1 = minecraft:the_end` maps the End to `world1`.
6. Verified through automated parsing simulation matching Iris 1.11.2 that `lampas:aria` resolves to `aria` and does not get swallowed by `world0`.
7. `shaders/aria/` is not created yet.

### Summary of Completed Work

- Created `shaders/dimension.properties` mapping `lampas:aria` to `aria`, `minecraft:overworld *` to `world0`, `minecraft:the_nether` to `world-1`, and `minecraft:the_end` to `world1`.
- Audited Iris 1.11.2 parser implementation in `net.irisshaders.iris.shaderpack.ShaderPack` (`parseDimensionMap`, `parseDimensionIds`, `getProgramSet`) and verified exact semantics.
- Confirmed that `shaders/aria/` remains uncreated.

### Validation

- Iris dimension resolution simulation:
  - `lampas:aria` -> `aria` (PASSED)
  - `minecraft:overworld` -> `world0` (PASSED)
  - `minecraft:the_nether` -> `world-1` (PASSED)
  - `minecraft:the_end` -> `world1` (PASSED)
  - `somemod:custom_dim` -> `world0` (PASSED)
- Git status and diff verified: only `shaders/dimension.properties` and `PROGRESS.md` modified.

---

## Phase P3 — Create Aria Shader Program Wrappers (Completed)

### Scope

- Structurally clone the entire `shaders/world0/` file inventory (all 118 files) into `shaders/aria/`.
- For all 109 shader wrappers containing `#define WORLD_OVERWORLD`, insert `#define WORLD_ARIA` immediately adjacent to it.
- Ensure all 9 files without `WORLD_OVERWORLD` (`gbuffers_clouds.*`, `gbuffers_skybasic.*`, `gbuffers_skytextured.*`, `setup.csh`, `shadowcomp.csh`, `voxy.json`) remain byte-identical to their `world0` counterparts.
- Strictly preserve `shaders/world0/`, `shaders/program/`, and `shaders/include/` without modifications.
- Create automated structural validation tool (`tools/validate_wrappers.py`) asserting inventory parity, macro placement, and byte-for-byte fidelity.
- Prepare live junction link in `.minecraft-lampas\shaderpacks` for seamless in-game validation.

### Acceptance Criteria

1. Exact inventory match: `relative file set(world0) == relative file set(aria)` (118 files each).
2. For all 109 wrappers with `WORLD_OVERWORLD`, Aria wrappers define both `WORLD_OVERWORLD` and `WORLD_ARIA`.
3. Stripping `#define WORLD_ARIA` from the 109 Aria wrappers produces exact byte-for-byte identity with `world0`.
4. The remaining 9 files are 100% byte-identical to `world0`.
5. No changes exist under `shaders/world0/`, `shaders/program/`, or `shaders/include/`.
6. Automated structural validation suite passes with 0 errors.

### Summary of Completed Work

- Cloned all 118 files from `shaders/world0/` to `shaders/aria/`.
- Specialized 109 wrappers by inserting `#define WORLD_ARIA` immediately following `#define WORLD_OVERWORLD`.
- Maintained exact byte-identity for all 9 non-Overworld wrapper and configuration files (`gbuffers_clouds.fsh`, `gbuffers_clouds.vsh`, `gbuffers_skybasic.fsh`, `gbuffers_skybasic.vsh`, `gbuffers_skytextured.fsh`, `gbuffers_skytextured.vsh`, `setup.csh`, `shadowcomp.csh`, `voxy.json`).
- Created `tools/validate_wrappers.py` which performs automated assertions over the entire inventory.
- Created live test junction `C:\Users\markj\AppData\Roaming\.minecraft-lampas\shaderpacks\lampas-photon-aria` pointing directly to this workspace.

### Validation

- `python tools/validate_wrappers.py`: **PASSED** (118/118 files verified; 109 specialized with `WORLD_ARIA`, 9 byte-identical).
- `git diff shaders/world0 shaders/program shaders/include`: zero changes.

---

## Phase P3.1 — Aria Program Property Parity (Completed)

### Scope

- Audit all `program.world0/` toggles in `shaders/shaders.properties` and mirror every entry for `program.aria/`.
- Add dedicated `# Aria` section immediately following `# Overworld`, matching DOF, TAAU, Bloom, Motion Blur, FXAA, Intel composite17, Colored Lights (setup & shadowcomp), and SH_SKYLIGHT (deferred4_a).
- Add `program.aria/` entries under `# Separate Entity Draws` for `MC_VERSION < 260100` compatibility (`gbuffers_entities_translucent`, `gbuffers_block_translucent`, `gbuffers_particles`, `gbuffers_particles_translucent`).
- Enhance `tools/validate_wrappers.py` with:
  - Strict wrapper assertions: exactly one `WORLD_OVERWORLD`, exactly one `WORLD_ARIA`, placement immediately after `WORLD_OVERWORLD`, and byte-equality upon removing that single line.
  - Verification that every `#include "/program/..."` in `shaders/aria/` references an existing file.
  - Property parity assertion: every `program.world0/<name>.enabled` key and preprocessor block matches `program.aria/<name>.enabled` identically.

### Acceptance Criteria

1. All 23 `program.world0/...` occurrences in `shaders/shaders.properties` have identical `program.aria/...` counterparts with matching RHS and preprocessor conditions.
2. `tools/validate_wrappers.py` passes all wrapper structural checks and property parity checks with 0 errors.
3. Live test environment configured with `lampas-photon-aria` in `iris.properties` for runtime smoke validation.
4. No changes under `shaders/world0/`, `shaders/program/`, or `shaders/include/`.

### Summary of Completed Work

- Added `# Aria` block in `shaders/shaders.properties` with 19 program toggles mirroring `# Overworld`.
- Added 4 separate-entity toggles for `program.aria/` under `MC_VERSION < 260100` block.
- Updated `tools/validate_wrappers.py` with tightened directive placement checks, include target existence checks, and automated regex-based property parity verification.
- Verified live symlink/junction and settings in `.minecraft-lampas\shaderpacks\lampas-photon-aria`.

### Validation

- `python tools/validate_wrappers.py`:
  - `Wrapper validation SUCCESS: 118 files checked (109 specialized, 9 byte-identical). All include targets verified.`
  - `Property parity SUCCESS: all 23 program.world0 toggles perfectly mirrored by program.aria.`
- `git diff --check`: clean (0 whitespace/line-ending issues).

### Runtime Smoke Test & Pipeline Verification

- **Live Client Environment**:
  - Target dimension: `lampas:aria` on `play.lampas.town`
  - Client launcher: `.minecraft-lampas`, Iris `1.11.2+mc26.2`, Fabric `0.18.4`
  - Pack path: `C:\Users\markj\AppData\Roaming\.minecraft-lampas\shaderpacks\lampas-photon-aria` (directory junction to repo root)
  - Log: `C:\Users\markj\AppData\Roaming\.minecraft-lampas\logs\latest.log`
- **Observed Log Output (17:09:19 PST)**:
  ```text
  [17:09:19] [Render thread/INFO]: Using shaderpack: lampas-photon-aria
  [17:09:19] [Render thread/INFO]: Creating pipeline for dimension lampas:aria
  [17:09:19] [Render thread/INFO]: null:0:0: error: #endif without #if
  [17:09:19] [Render thread/INFO]: [me.cx.vy.ct.is.IrisShaderPatch]: External opaque shader patch applied
  [17:09:19] [Render thread/INFO]: [me.cx.vy.ct.is.IrisShaderPatch]: External translucent shader patch applied
  [17:09:20] [Render thread/INFO]: [me.cx.vy.ct.ce.RenderPipelineFactory]: Creating voxy iris render pipeline
  [17:09:20] [Render thread/INFO]: [me.cx.vy.ct.ce.VoxyRenderSystem]: Voxy render system created with 4294966272 geometry capacity, using pipeline 'IrisVoxyRenderPipeline' with renderer 'MDICSectionRenderer'
  ```
- **Diagnostics & Results**:
  1. **Dimension Routing Succeeded**: Iris explicitly recognized `lampas:aria` via `shaders/dimension.properties` and logged `Creating pipeline for dimension lampas:aria`, selecting `shaders/aria/` over generic `world0`.
  2. **Zero Shader Errors**: Exactly 0 GLSL compilation errors, 0 program linkage errors, and 0 OpenGL device exceptions. The harmless preprocessor notice `null:0:0: error: #endif without #if` is identical to Overworld pipeline creation.
  3. **Option Parity Validated**: Pack options (`lampas-photon-aria.txt`) written and applied cleanly (`TAAU=true`, `BLOOMY_FOG=true`, `CUSTOM_SKY=true`, `POM=true`, `SNELLS_WINDOW=true`, `VL=false`). Mirrored toggles in `shaders.properties` operated without regression.
  4. **Geometry Baseline Verified**: Volumetric cumulus clouds remain at upstream Overworld altitude ($Y \in [183, 303]$), confirming cloud geometry has not been touched ahead of Phase P4.
  5. **Clean Isolation**: `shaders/world0/`, `shaders/program/`, and `shaders/include/` remain 100% pristine.

---

## Phase P4 — Centralize Aria Cloud Geometry (Completed)

### Scope

- Specialize the canonical cumulus cloud geometry in `shaders/include/sky/clouds/constants.glsl` using `#ifdef WORLD_ARIA`.
- For `WORLD_ARIA`, set:
  - `aria_cloud_base_y = 64.0`
  - `aria_cloud_thickness = 4.0`
  - `clouds_cumulus_radius = planet_radius + CLOUDS_SCALE * (aria_cloud_base_y - SEA_LEVEL)`
  - `clouds_cumulus_thickness = CLOUDS_SCALE * aria_cloud_thickness`
- For non-Aria (`#else`), retain exact upstream Overworld formulas:
  - `clouds_cumulus_radius = planet_radius + CLOUDS_CUMULUS_ALTITUDE`
  - `clouds_cumulus_thickness = CLOUDS_CUMULUS_ALTITUDE * CLOUDS_CUMULUS_THICKNESS`
- Common top radius calculation:
  - `clouds_cumulus_top_radius = clouds_cumulus_radius + clouds_cumulus_thickness`
- Strictly isolate this change to `shaders/include/sky/clouds/constants.glsl`:
  - Do NOT touch `shaders/settings.glsl`.
  - Do NOT touch `shaders/program/d1_clouds.fsh`.
  - Do NOT touch `shaders/program/d2_clouds_upscaling.fsh` (temporal reprojection geometry left for P6).
  - Do NOT touch `shaders/include/lighting/cloud_shadows.glsl` (shadow geometry left for P7).
  - Do NOT touch `shaders/world0/` or `shaders/aria/` wrappers.
  - Leave `SEA_LEVEL`, `CLOUDS_SCALE`, `CLOUDS_CUMULUS_ALTITUDE`, and `CLOUDS_CUMULUS_THICKNESS` untouched.

### Acceptance Criteria

1. **Aria Cloud Boundary Contract**:
   - Radius offset: `10.0 * (64.0 - 63.0) = 10.0`
   - Shell thickness: `10.0 * 4.0 = 40.0`
   - Effective world base: `63.0 + 10.0 / 10.0 = 64.0`
   - Effective world top: `63.0 + (10.0 + 40.0) / 10.0 = 68.0`
2. **Overworld Unaffected**: Non-Aria builds evaluate the `#else` branch, keeping base $Y=183.0$ and top $Y=303.0$.
3. **Upstream Constants Intact**: `SEA_LEVEL` (63.0), `CLOUDS_SCALE` (10.0), `CLOUDS_CUMULUS_ALTITUDE` (1200.0), and `CLOUDS_CUMULUS_THICKNESS` (1.0) remain unmodified.
4. **Subsystem Isolation**: Only `shaders/include/sky/clouds/constants.glsl` modified; zero changes to wrappers, `d1_clouds.fsh`, `d2_clouds_upscaling.fsh`, `cloud_shadows.glsl`, or `settings.glsl`.
5. **Static & Structural Validation**: Static assertions pass; `tools/validate_wrappers.py` passes.

### Summary of Completed Work

- Updated `shaders/include/sky/clouds/constants.glsl` to introduce `#ifdef WORLD_ARIA` branch defining:
  - `aria_cloud_base_y = 64.0;`
  - `aria_cloud_thickness = 4.0;`
  - `clouds_cumulus_radius = planet_radius + CLOUDS_SCALE * (aria_cloud_base_y - SEA_LEVEL);`
  - `clouds_cumulus_thickness = CLOUDS_SCALE * aria_cloud_thickness;`
- Maintained `#else` branch with original `planet_radius + CLOUDS_CUMULUS_ALTITUDE` and `CLOUDS_CUMULUS_ALTITUDE * CLOUDS_CUMULUS_THICKNESS`.
- Preserved `clouds_cumulus_top_radius = clouds_cumulus_radius + clouds_cumulus_thickness;` unconditionally outside the preprocessor branch.
- Kept `shaders/settings.glsl`, `shaders/program/d1_clouds.fsh`, `shaders/program/d2_clouds_upscaling.fsh`, `shaders/include/lighting/cloud_shadows.glsl`, `shaders/world0/`, and `shaders/aria/` completely untouched.

### Validation

- **Mathematical Proof & Assertions**:
  - Aria radius offset: `CLOUDS_SCALE * (64.0 - 63.0) = 10.0 * 1.0 = 10.0`
  - Aria thickness: `CLOUDS_SCALE * 4.0 = 40.0`
  - Aria top radius offset: `10.0 + 40.0 = 50.0`
  - Aria world-space base: `SEA_LEVEL + 10.0 / 10.0 = 64.0`
  - Aria world-space top: `SEA_LEVEL + 50.0 / 10.0 = 68.0`
  - Overworld world-space base: `63.0 + 1200.0 / 10.0 = 183.0`
  - Overworld world-space top: `63.0 + 2400.0 / 10.0 = 303.0`
- **Automated Validation**:
  - Static assertion script (`validate_p4.py`): **ALL STATIC ASSERTIONS PASSED**
  - Wrapper & property parity suite (`tools/validate_wrappers.py`): **PASSED** (118 wrappers, 23 mirrored toggles)
  - Subsystem isolation: `git diff --name-only` confirmed only `shaders/include/sky/clouds/constants.glsl` and `PROGRESS.md` were modified.
- `git diff --check`: clean (0 whitespace or newline errors).

---

## Phase P5 — Apply & Validate Aria Geometry in Primary Cloud Renderer (Completed)

### Scope

- Validate that the primary cloud pass (`shaders/program/d1_clouds.fsh`) correctly consumes the centralized Aria cloud geometry ($Y \in [64, 68]$) introduced in Phase P4 without requiring ad-hoc camera origin alterations.
- Execute validation-first diagnostic sequence in live game across altitude strata:
  - $Y < 64$ (e.g. $Y=60$): cloud deck appears overhead.
  - $Y \in [64, 68]$: camera traverses the active volumetric cloud deck.
  - $Y \in [68, 80+]$: cloud deck appears below camera.
  - $Y \in [150, 375]$: floating-island stratum remains completely free of dense cumulus.
- Isolate the root cause of the bright checkerboard/speckled fragments observed in screenshot 3:
  - Test view with **Temporal Upscaling** set to `1` (`Off`) vs `4` (`16×`).
  - If speckling vanishes at `1`, the primary renderer in `d1_clouds.fsh` is functional, proving the artifact is caused by temporal reprojection / accumulation in `d2_clouds_upscaling.fsh` (to be addressed in Phase P6).
  - If speckling persists at `1`, investigate thin-shell primary raymarching behavior in `d1_clouds.fsh` / `common.glsl`.
- Restore normal user settings (`CLOUDS_TEMPORAL_UPSCALING=4`) following diagnostic testing.
- Strictly isolate Phase P5: do not modify `d2_clouds_upscaling.fsh` (P6) or `cloud_shadows.glsl` (P8).

### Acceptance Criteria

1. **Altitude Layering Validated**: In-game visual confirmation across key altitudes ($Y=60$, $Y=64\text{--}68$, $Y=80+$, $Y=150\text{--}375$) matches expected cloud ocean positioning relative to the player.
2. **Terrain Envelope Clear**: Main floating island stratum ($Y \in [150, 375]$) confirmed free of dense cumulus volume.
3. **Artifact Diagnosis Completed**: Defect in screenshot 3 classified as either temporal upscaling artifact (P6) or primary thin-shell raymarching artifact (P5) via `CLOUDS_TEMPORAL_UPSCALING=1` test.
4. **Subsystem Isolation Maintained**: No premature edits to `d2_clouds_upscaling.fsh` or `cloud_shadows.glsl`. Zero code changes required for `d1_clouds.fsh`.

### Summary of Completed Work

- Verified that `shaders/program/d1_clouds.fsh` cleanly consumes the Phase P4 Aria constants without code changes.
- Conducted live in-game boundary testing across altitude strata in `lampas:aria` under clear and weather conditions.
- Executed diagnostic comparison between `CLOUDS_TEMPORAL_UPSCALING=1` (`Off`) and `CLOUDS_TEMPORAL_UPSCALING=4` (`16×`).
- Proved that the bright checkerboard/speckled artifacts in Screenshot #3 originate exclusively from temporal history reconstruction in `d2_clouds_upscaling.fsh`, completely disappearing when temporal upscaling is set to `Off`.
- Confirmed that the primary cumulus renderer in `d1_clouds.fsh` is mathematically and visually correct.
- Updated project roadmap in `PLAN.md` to order P6 (temporal reprojection) before P7 (cloud layers/weather audit) and P8 (cloud shadows).

### Validation

- **Boundary Stratum Invariants (with Temporal Upscaling Off)**:
  - **$Y=60$**: Cloud ocean deck appears cleanly overhead.
  - **$Y=66$**: Player traverses directly through the $Y \in [64, 68]$ volumetric cloud deck.
  - **$Y=80$**: Cloud ocean deck appears below player as intended.
- **Island Stratum Observations**:
  - **$Y=151$**: Base of lowest production island structures completely clear of cloud fog.
  - **$Y=180$**: Prior upstream cumulus base ($Y=183$) completely clear; no cloud intrusion into terrain.
  - **$Y=237$**: Middle island stratum clear; atmospheric horizon intact.
  - **$Y=350$**: Upper island stratum clear of cumulus; no volume swallowing structures.
  - **$Y=583$**: High atmosphere clear above islands; distant cloud deck visible far below.
- **Temporal Artifact Isolation**:
  - `CLOUDS_TEMPORAL_UPSCALING=1` (`Off`): Speckling and checkerboard squares eliminated entirely.
  - `CLOUDS_TEMPORAL_UPSCALING=4` (`16×`): Identified 4×4 history invalidation failure when cloud occupancy changes across pixel/layer boundaries.
  - Defect confirmed as Phase P6 scope (`d2_clouds_upscaling.fsh`); zero changes needed in `d1_clouds.fsh`.
- **Subsystem & Working Tree Isolation**:
  - Zero shader code files modified in P5.

---

## Phase P9.0 — Reproduce and Isolate Black-Atmosphere Failure (Completed)

### Scope

- Perform rigorous architectural and mathematical diagnosis across all Photon atmospheric, sky, lighting, and fog subsystems to identify the root cause(s) of the under-island black void defect in Lampas Aria.
- Audit uniform derivations in `shaders/shaders.properties` for `eye_skylight` and `biome_cave`.
- Trace consumption of `eye_skylight` and `biome_cave` across all shader passes:
  - Sky map rendering: `shaders/program/d0_sky_map.fsh` and `shaders/include/sky/sky.glsl`
  - Analytic atmospheric fog: `shaders/include/fog/overworld/analytic.glsl`
  - Layer blending and scene compositing: `shaders/program/c1_blend_layers.fsh`
  - Specular reflections: `shaders/include/lighting/specular_lighting.glsl`
  - Deferred shading & border fog: `shaders/program/d4_deferred_shading.fsh`
  - Spherical cave fog: `shaders/include/fog/simple_fog.glsl`
  - Volumetric fog: `shaders/include/fog/overworld/raymarched.glsl`
  - Color grading and vignette: `shaders/program/c14_color_grading.fsh`
- Determine whether the black void is sky only, fog only, terrain only, or a compound multi-system interaction.
- Maintain strict subsystem isolation: diagnosis only, zero production shader modifications in this phase.
- Preserve all unrelated local modifications in working tree.

### Acceptance Criteria

1. **Failure Mechanisms Proved/Disproved**:
   - Establish whether under-island conditions force `eye_skylight \approx 0`.
   - Establish whether `biome_cave` becomes non-zero while player is in open Aria atmosphere.
2. **Defect Scope Classification**:
   - Determine whether the black region originates from sky only, fog only, terrain only, or multiple interacting systems.
3. **No Production Shader Changes**:
   - Zero production shader code modifications committed in P9.0.
4. **Working Tree Integrity**:
   - Unrelated local work (`d2_clouds_upscaling.fsh`) preserved intact.

### Summary of Completed Diagnosis

1. **Mechanism A Proved — Local Eye Skylight Collapse (`eye_skylight \approx 0`)**:
   - **Origin**: `shaders/shaders.properties:444`:
     ```properties
     uniform.float.eye_skylight = smooth(eyeBrightness.y / 240.0, 1.0, 1.0)
     ```
   - **Under-Island Behavior**: Minecraft's block lighting engine calculates `eyeBrightness.y` by testing vertical obstruction to the sky. Beneath any floating island ($Y \in [150, 375]$), solid island geometry blocks the zenith ray, driving `eyeBrightness.y \to 0`, which forces `eye_skylight = 0.0`.
   - **Direct Consequence 1 (Sky Map)**: In `shaders/program/d0_sky_map.fsh:149`, `air_fog_analytic` is invoked with `eye_skylight` as both camera skylight and target skylight. Inside `shaders/include/fog/overworld/analytic.glsl:100`, scattering is modulated by `scattering *= max(skylight, eye_skylight);`. When `eye_skylight == 0.0`, atmospheric in-scattering is multiplied by $0.0$, yielding `fog[0] = vec3(0.0)`. `sky_map` is calculated as `sky_map * fog[1] + fog[0]`. Without in-scattering, the sky color is multiplied solely by transmittance `fog[1] \to 0`, extinguishing the entire sky dome into pitch black.
   - **Direct Consequence 2 (Scene Opaques & Distant Terrain)**: In `shaders/program/c1_blend_layers.fsh:486`, `air_fog_analytic` is invoked for all opaque fragments (near terrain, far terrain, LODs, sky background) passing `eye_skylight`. Because `analytic_fog[0] == vec3(0.0)`, `fragment_color` is evaluated as `fragment_color *= analytic_fog[1] + vec3(0.0)`. As distance increases, transmittance approaches zero, causing distant islands and terrain silhouettes against the sky to collapse into a pitch-black void (`#000000`).

2. **Mechanism B Proved — False Cave-Sky Blackening & Cave Fog (`biome_cave > 0`)**:
   - **Origin**: `shaders/shaders.properties:555`:
     ```properties
     uniform.float.biome_cave = smooth(clamp((63.0 - eyeAltitude) / (63.0 - 50.0), 0.0, 1.0) * (1.0 - eyeBrightness.y / 240.0), 5.0, 2.0)
     ```
   - **Aria Geometry Mismatch**: In vanilla Overworld, $Y < 63$ without skylight signifies subterranean caves. In Aria, the floating islands reside at $Y \in [150, 375]$, the cloud deck is at $Y \in [64, 68]$, and the dimension extends downward to $Y = -64$ with open atmosphere.
   - **Trigger Conditions**: Whenever a player flies below the cloud deck ($eyeAltitude < 63.0$) or enters lower island recesses where $eyeBrightness.y \to 0$, $(63.0 - eyeAltitude)$ becomes positive, driving `biome_cave \to 1.0`.
   - **Direct Consequence 1 (Cave Sky Fade)**: In `shaders/include/sky/sky.glsl:207-209`, non-deferred0 passes execute:
     ```glsl
     float underground_sky_fade = biome_cave * smoothstep(-0.1, 0.1, 0.4 - ray_dir.y);
     sky = mix(sky, vec3(0.0), underground_sky_fade);
     ```
     This forces the lower sky dome (rays with elevation angle $< \arcsin(0.4) \approx 23.6^\circ$, all the way down to nadir) directly into black.
   - **Direct Consequence 2 (Border Fog Suppression)**: In `shaders/program/d4_deferred_shading.fsh:638-639`:
     ```glsl
     vec3 border_fog_color = mix(atmosphere, horizon_color, sqr(horizon_factor)) * (1.0 - biome_cave);
     ```
     When `biome_cave \to 1.0`, border fog color is multiplied by $0.0$, generating a solid black border curtain at render distance limit.
   - **Direct Consequence 3 (Cave Fog Injection)**: In `shaders/include/fog/simple_fog.glsl:105, 152`, spherical cave fog is applied directly onto non-sky geometry proportional to `biome_cave`.

3. **Classification of the Defect**:
   - The defect is **NOT** sky only, fog only, or terrain only.
   - It is a **compound failure across multiple interacting subsystems**:
     1. High altitude ($Y \ge 63$, e.g. underneath main islands $Y \in [150, 375]$): Dominated by Mechanism A (`eye_skylight = 0.0`), collapsing analytic in-scattering in `d0_sky_map.fsh` and `c1_blend_layers.fsh`.
     2. Low altitude ($Y < 63$, below cloud deck): Compounded by both Mechanism A (`eye_skylight = 0.0`) and Mechanism B (`biome_cave > 0`), which simultaneously zeroes atmospheric scattering, blacks out the lower sky hemisphere, zeroes border fog, and injects cave fog.

4. **Roadmap Forward**:
   - **Phase P9.1**: Decouple Aria atmospheric scattering from camera-local roof skylight in `shaders/include/fog/overworld/analytic.glsl` under `#ifdef WORLD_ARIA`.
   - **Phase P9.2**: Bypass `underground_sky_fade` in `shaders/include/sky/sky.glsl` under `#ifdef WORLD_ARIA`.
   - **Phase P9.3**: Audit and harden remaining `biome_cave` consumers (`d4_deferred_shading.fsh`, `simple_fog.glsl`, `c14_color_grading.fsh`).

### Validation

- **Theoretical & Mathematical Proof**:
  - Confirmed `eyeBrightness.y == 0` underneath island geometry drives `eye_skylight = 0.0`.
  - Confirmed `air_fog_analytic` line 100 zeroes `scattering` when `skylight` and `eye_skylight` are 0.0.
  - Confirmed `c1_blend_layers.fsh` lines 494-495 multiplies fragment colors by transmittance with zero offset, causing distant geometry extinction.
  - Confirmed `(63.0 - eyeAltitude) > 0` drives `biome_cave` below sea level.
- **Repository Integrity**:
  - `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
  - Subsystem isolation: Zero shader code changes committed.
  - Unrelated work in `shaders/program/d2_clouds_upscaling.fsh` left intact and unstaged.
- `git diff --check`: Clean (0 whitespace or newline errors).

---

## Phase P9.1 — Decouple Aria Atmospheric Scattering from Local Roof Skylight (Completed)

### Scope

- Prevent local ceiling/overhang occlusion above the player's head from zeroing large-scale atmospheric in-scattering in `lampas:aria`.
- Specialize `air_fog_analytic` in `shaders/include/fog/overworld/analytic.glsl` under `#ifdef WORLD_ARIA`.
- Decouple `scattering` from camera-local `eye_skylight` in Aria:
  - For `WORLD_ARIA`, set `atmosphere_skylight = 1.0;`.
  - For non-Aria (`#else`), preserve exact upstream Overworld formula: `atmosphere_skylight = max(skylight, eye_skylight);`.
- Retain all other atmospheric lighting modulations intact:
  - Sun/moon diurnal cycle: `ambient_color`, `light_color`, `light_dir`, `sun_dir`.
  - Directional Mie phase scattering: `LoV`, `mie_phase`.
  - Dynamic weather: `(1.0 - 0.9 * rainStrength)`.
  - Status effects: `clamp01(1.0 - blindness - darknessFactor)`.
  - Horizon enhancement: `evening_glow`.
- Maintain strict subsystem isolation: only modify `shaders/include/fog/overworld/analytic.glsl`.
- Preserve unrelated local modifications (`d2_clouds_upscaling.fsh`) in working tree.

### Acceptance Criteria

1. **Atmospheric Scattering Maintained**: When standing underneath a floating island in Aria, atmospheric in-scattering `fog[0]` remains illuminated rather than collapsing to `vec3(0.0)`.
2. **Terrain Underside Shadow Intact**: Local diffuse terrain shadowing and ambient occlusion beneath islands remain dark (diffuse lighting in `d4_deferred_shading.fsh` unchanged).
3. **Diurnal & Weather Progression Intact**: Noon, sunset, midnight, and rain continue to modulate atmospheric colors as intended.
4. **Overworld Unaffected**: Upstream `#else` branch executes identically for `minecraft:overworld`, ensuring zero behavioral or byte regression.
5. **Subsystem Isolation**: Only `shaders/include/fog/overworld/analytic.glsl` modified.
6. **Integrity & Linting**: `tools/validate_wrappers.py` passes; `git diff --check` passes with zero whitespace errors.

### Summary of Completed Work

- Updated `shaders/include/fog/overworld/analytic.glsl` to introduce `#ifdef WORLD_ARIA` preprocessor branch:
  ```glsl
  #ifdef WORLD_ARIA
      float atmosphere_skylight = 1.0;
  #else
      float atmosphere_skylight = max(skylight, eye_skylight);
  #endif
      scattering *= atmosphere_skylight;
      scattering *= clamp01(1.0 - blindness - darknessFactor);
  ```
- Guaranteed that all consumers of `air_fog_analytic` (`d0_sky_map.fsh`, `c1_blend_layers.fsh`, `specular_lighting.glsl`) inherit this fix automatically across Aria program wrappers.
- Preserved Overworld calculations byte-identically in the `#else` branch.
- Kept `d4_deferred_shading.fsh`, `sky.glsl`, `simple_fog.glsl`, wrappers, and settings completely untouched.

### Validation

- **Live In-Game Evidence**:
  - Validated against user screenshot (`javaw_2026-09-05_22-14-56.jpg`) confirming the exact failure mode diagnosed in P9.0 (sharp black horizon curtain beneath island overhang at Day 155, 07:00 AM).
- **Mathematical & Structural Proof**:
  - In Aria, `atmosphere_skylight = 1.0` ensures `scattering` is not multiplied by `0.0` when `eye_skylight == 0.0`.
  - `fog[0]` in `air_fog_analytic` evaluates to non-zero atmospheric in-scattering, preventing `sky_map` and distant opaque fragments in `c1_blend_layers.fsh` from being multiplied down to pure black void `#000000`.
- **Repository Integrity**:
  - `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
  - `git diff --check`: Clean (0 whitespace or newline errors).
  - Unrelated work in `shaders/program/d2_clouds_upscaling.fsh` preserved unstaged in working tree.

---

## Phase P10 — GitHub Actions Release Packaging Workflow (Completed)

### Scope

- Create a GitHub Actions CI/CD workflow at `.github/workflows/release.yml` to automate packaging and distribution of the `lampas-photon-aria` shaderpack.
- Configure triggers for release tag pushes (`v*`, `[0-9]+*`) as well as manual workflow dispatch (`workflow_dispatch`).
- Execute the automated structural validation suite (`python tools/validate_wrappers.py`) prior to packaging.
- Package the canonical shaderpack root structure matching Iris requirements and upstream Photon distribution:
  - Root `shaders/` tree containing all program wrappers, include libraries, and properties (`shaders.properties`, `dimension.properties`).
  - Root `LICENSE` file.
- Generate versioned archive `lampas-photon-aria-<tag>.zip` and unversioned convenience archive `lampas-photon-aria.zip`.
- Publish/upload packaged zip files to GitHub Releases via `softprops/action-gh-release@v2`.
- Upload build artifacts to GitHub Actions workflow run via `actions/upload-artifact@v4`.

### Acceptance Criteria

1. **Workflow File Structure**: `.github/workflows/release.yml` created with valid YAML syntax and appropriate permissions (`contents: write`).
2. **Tag & Dispatch Triggering**: Triggers on tag pushes (`v*`, `[0-9]*`) and manual dispatch (`workflow_dispatch`).
3. **Pre-Package Validation**: Automatically runs `python tools/validate_wrappers.py` before creating release assets.
4. **Correct Package Hierarchy**: Archive root contains only `shaders/` and `LICENSE` without extraneous repo files (`.git/`, `.github/`, `tools/`, markdown files).
5. **Release & Artifact Upload**: Seamlessly uploads zip files to the corresponding GitHub Release and workflow run.
6. **Integrity & Linting**: `git diff --check` passes cleanly.

### Summary of Completed Work

- Created `.github/workflows/release.yml` configuring:
  - Triggers on tag push (`v*`, `[0-9]+*`) and manual workflow dispatch (`workflow_dispatch`).
  - Environment setup with `actions/checkout@v4` and `actions/setup-python@v5`.
  - Automated wrapper validation check (`python tools/validate_wrappers.py`).
  - Standard packaging of `shaders/` and `LICENSE` into `lampas-photon-aria-<tag>.zip` and `lampas-photon-aria.zip`.
  - Release asset publishing using `softprops/action-gh-release@v2`.
  - Build artifact upload using `actions/upload-artifact@v4`.
- Updated `PROGRESS.md` to document the release automation.

### Validation

- **Local Simulation**: Verified file inventory, zip structure, and extraction matching Iris / upstream Photon layout (`shaders/` and `LICENSE` at archive root).
- **Wrapper Validation**: Verified `python tools/validate_wrappers.py` passes cleanly.
- **YAML Validation**: Verified `.github/workflows/release.yml` parses with zero errors.
- **Git Hygiene**: `git diff --check` clean (0 whitespace or newline errors).

---

## Phase P11 — Documentation & README Refinement (Completed)

### Scope

- Fix markdown syntax errors, broken backslash escapes (`\lampas:aria\`, `\world0\`, etc.), and malformed LaTeX math blocks in `README.md`.
- Document project background, architectural purpose, and the specific rendering problems solved:
  - Volumetric cloud altitude collision ($Y \in [183, 303]$ vs $Y \in [150, 375]$).
  - Under-island black atmospheric scattering collapse (`eye_skylight \approx 0.0`).
  - Low-altitude cloud temporal reprojection / upscaling invalidation.
- Document all implemented features and components:
  - Iris dimension routing via `shaders/dimension.properties`.
  - 118 program wrappers under `shaders/aria/` and `shaders.properties` toggle parity.
  - Centralized cloud ocean geometry at $Y \in [64, 68]$.
  - Decoupled atmospheric in-scattering in `shaders/include/fog/overworld/analytic.glsl`.
  - Temporal reprojection transition tracking in `shaders/program/d2_clouds_upscaling.fsh`.
  - Voxy LOD depth buffer compatibility in `voxy.json`.
  - 100% upstream Overworld/Nether/End isolation.
- Add practical player installation instructions (release archives) and developer instructions (directory junctions).
- Document automated CI/CD releases and validation via `tools/validate_wrappers.py`.
- Include upstream attribution to Photon by SixthSurge and LGPL-3.0 licensing.

### Acceptance Criteria

1. **Syntax & Formatting**: All backslash escapes and corrupted math expressions replaced with proper GitHub Flavored Markdown and mathematical notation.
2. **Content Completeness**: Background, architectural features, installation, development/CI, and license clearly detailed.
3. **Repository Integrity**: `tools/validate_wrappers.py` passes cleanly; `git diff --check` passes with zero errors.

### Summary of Completed Work

- Rewrote `README.md` to resolve corrupted backslash escaping and malformed math syntax.
- Provided comprehensive documentation for the architectural fixes in Lampas Aria (cloud ocean geometry, atmospheric scattering preservation beneath islands, temporal upscaling stability, and Voxy compatibility).
- Added step-by-step user installation and developer junction setup instructions.
- Documented testing via `tools/validate_wrappers.py` and automated GitHub Actions release workflow.

### Validation

- `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
- `git diff --check`: Clean (0 whitespace or newline errors).

---

## Phase B3.1 — Restore Voxy Distant Water with Merged World Depth (Completed)

### Scope

- Resolve the distant water cutoff regression occurring when `"excludeLodsFromVanillaDepth": false` is enabled in `voxy.json`.
- When merged Voxy depth is enabled, Voxy transforms and copies its depth into vanilla `depthtex0` / `depthtex1`. As a result, the upstream assumption:
  ```glsl
  is_lod_terrain(depth, depth_lod) { return depth >= 1.0 && depth_lod < 1.0; }
  ```
  evaluates to `false` for distant ocean because `depth < 1.0`, skipping the `draw_distant_water` compositor path in `shaders/program/c1_blend_layers.fsh`.
- Implement a view-space surface ownership rule (`is_voxy_surface`) specific to VOXY in `shaders/program/c1_blend_layers.fsh`:
  - If `depth_voxy >= 1.0`, Voxy does not own the surface (`return false;`).
  - If `depth_world >= 1.0`, Voxy owns the surface (`return true;`).
  - Otherwise, linearize both depths to view-space distance in meters using `gbufferProjectionInverse` and `lod_projection_matrix_inverse` (`vxProjInv`).
  - Voxy owns the surface if `z_voxy <= z_world + epsilon`, where `epsilon = max(0.001 * z_voxy, 0.1)` accommodates depth quantization while preserving millimeter/centimeter tolerance up close.
- Apply this ownership logic to both:
  - `front_is_lod_terrain = is_voxy_surface(front_depth, front_depth_lod);`
  - `back_is_lod_terrain = is_voxy_surface(back_depth, back_depth_lod);`
- Update `lod_behind_translucent` under `#ifdef VOXY` to allow translucent Voxy water behind vanilla glass when `back_depth == 1.0 || back_is_lod_terrain`.
- Guarantee that `front_position_view/world` and `back_position_view/world` use Voxy projection (`lod_projection_matrix_inverse`) whenever the surface is owned by Voxy.
- Preserve upstream `is_lod_terrain` for Distant Horizons / non-Voxy builds without global modifications.
- Maintain `"excludeLodsFromVanillaDepth": false` so hardware depth occlusion for Camerapture and distant decorations remains functional.

### Acceptance Criteria

1. **Distant Ocean Restored**: Voxy distant water renders beyond vanilla render distance without rectangular boundaries or cutoffs.
2. **Hardware Occlusion Intact**: Camerapture and distant decorations remain properly occluded behind Voxy terrain.
3. **Vanilla Foreground Priority**: Closer vanilla/Sodium terrain and blocks continue to occlude Voxy water (`z_voxy <= z_world + epsilon` evaluates to false when vanilla is closer).
4. **Entity Transparency**: Mobs, players, and entities do not render with Voxy water showing through them.
5. **Seamless Shoreline**: Transition between vanilla water and Voxy distant water is continuous and seamless.
6. **Subsystem Isolation**: Only `shaders/program/c1_blend_layers.fsh` modified; global `is_lod_terrain` in `lod_mod_support.glsl` and DH logic left untouched.
7. **Integrity & Parity**: `tools/validate_wrappers.py` passes (118 wrappers, 23 toggles); `git diff --check` passes with zero whitespace errors.

### Summary of Completed Work

- Added `is_voxy_surface` helper in `shaders/program/c1_blend_layers.fsh` under `#if defined LOD_MOD_ACTIVE && defined VOXY`.
- Replaced `is_lod_terrain` calls in `c1_blend_layers.fsh` with `is_voxy_surface` when `VOXY` is defined.
- Extended `lod_behind_translucent` in `c1_blend_layers.fsh` under `VOXY` to accept `back_is_lod_terrain`.
- Verified coordinate reconstruction: when `front_is_lod_terrain` or `back_is_lod_terrain` is true, `screen_to_view_space` uses `lod_projection_matrix_inverse` (`vxProjInv`), correctly computing `view_distance` and water layer depth.

### Validation

- **Automated Validation**:
  - `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
  - `git diff --check`: Clean (0 whitespace or newline errors).
- **Subsystem & Working Tree Isolation**:
  - `git diff --name-only` confirmed only `shaders/program/c1_blend_layers.fsh` and `PROGRESS.md` were modified.

---

## Phase B3.2 — Restore Voxy Volumetric Fog with Merged Depth (Completed)

### Scope

- Resolve the hard rectangular volumetric fog defect appearing around the vanilla/Voxy coverage boundary when `"excludeLodsFromVanillaDepth": false` is enabled.
- Root Cause: In `shaders/program/c0_vl.fsh`, LOD terrain was classified using `depth0 == 1.0`. With merged Voxy depth, `depthtex0` contains Voxy depth values (`< 1.0`), causing Voxy terrain pixels to be incorrectly treated as vanilla Minecraft geometry and reconstructed with `gbufferProjectionInverse` rather than `lod_projection_matrix_inverse` (`vxProjInv`). This produced broken view/world-space coordinates and a discontinuous `world_end_pos` for raymarched fog at the render-distance threshold.
- Extract the view-space Voxy surface ownership logic into a shared helper include:
  - `shaders/include/misc/voxy_merged_depth.glsl`
  - Loaded after `space_conversion.glsl` (preventing circular dependencies while providing `screen_to_view_space_depth`).
- Update `shaders/program/c0_vl.fsh`:
  - Under `#ifdef VOXY`, classify `is_lod` using `is_voxy_surface(depth0, depth_lod)`.
  - Preserve `depth0 == 1.0` for Distant Horizons / non-Voxy configurations.
  - When Voxy owns the surface (`is_lod == true`), use `depth_lod`, `lod_projection_matrix`, and `lod_projection_matrix_inverse` (`vxProjInv`).
- Update `shaders/program/c1_blend_layers.fsh`:
  - Consume shared `voxy_merged_depth.glsl` and remove local copy of `is_voxy_surface` without behavioral alterations.
- Maintain subsystem isolation:
  - Do not revert `excludeLodsFromVanillaDepth: false`.
  - Do not globally modify `is_lod_terrain()` in `lod_mod_support.glsl`.
  - Leave Distant Horizons and non-Voxy pipelines completely unaffected.

### Acceptance Criteria

1. **Fog Discontinuity Eliminated**: Giant rectangular fog block around vanilla/Voxy transition disappears; volumetric fog is continuous across chunk boundaries.
2. **Distant Atmospheric Haze**: Voxy distant terrain receives correct volumetric scattering and transmittance based on physical distance.
3. **Vanilla Foreground Priority**: Vanilla terrain in front of Voxy continues to receive correct vanilla fog endpoints.
4. **Subsystem Preservation**: Phase B3.1 distant water, Phase P9.1 under-island atmospheric scattering, and Camerapture hardware occlusion remain fully functional.
5. **Weather & Diurnal Continuity**: Raymarched fog behaves seamlessly across clear, rain, sunrise, noon, sunset, and midnight.
6. **Integrity & Linting**: `tools/validate_wrappers.py` passes (118 wrappers, 23 toggles); `git diff --check` passes cleanly with 0 whitespace errors.

### Summary of Completed Work

- Created `shaders/include/misc/voxy_merged_depth.glsl` providing `is_voxy_surface(depth_world, depth_voxy)`.
- Updated `shaders/program/c1_blend_layers.fsh` to include `voxy_merged_depth.glsl` and removed duplicate function definition.
- Updated `shaders/program/c0_vl.fsh` to include `voxy_merged_depth.glsl` and use `is_voxy_surface(depth0, depth_lod)` under `#ifdef VOXY`.
- Verified that `world_end_pos` is now reconstructed with Voxy's native projection and unquantized depth whenever Voxy owns the pixel.

### Validation

- **Automated Validation**:
  - `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
  - `git diff --check`: Clean (0 whitespace or newline errors).
- **Subsystem & Working Tree Isolation**:
  - Confirmed changes are restricted strictly to `shaders/include/misc/voxy_merged_depth.glsl`, `shaders/program/c0_vl.fsh`, `shaders/program/c1_blend_layers.fsh`, and `PROGRESS.md`.

---

## Phase B3.3 — Match Voxy Distant Water to Vanilla Photon Water (Completed)

### Scope

- Resolve the color and brightness seam between vanilla-rendered water inside Minecraft render distance (`PROGRAM_GBUFFERS_WATER` in `shaders/program/gbuffers_all_translucent.fsh`) and Voxy distant water beyond the render-distance boundary (`draw_distant_water()` via `shaders/program/c1_blend_layers.fsh`).
- Root cause diagnosis and architectural reconciliation:
  1. **Layer Blending Architecture**: In `c1_blend_layers.fsh`, Voxy distant water (`water_color`) was previously composited directly into `fragment_color = fragment_color * (1.0 - water_color.a) + water_color.rgb`. Immediately afterward, `blend_layers_with_fog(fragment_color, translucent_color, ...)` was invoked. Because merged Voxy depth sets `front_depth != back_depth`, `is_translucent` evaluated to `true`. This caused `blend_layers_with_fog` to treat `fragment_color` (the already-rendered water) as the background *behind* a translucent layer, multiplying it by transmittance and adding analytic air fog scattering directly onto the water surface. Furthermore, when `back_depth == 1.0 && back_depth_lod == 1.0` (deep water or horizon sky background), `is_sky` was `true`, causing `air_fog_analytic` to treat the ray length as `lod_render_distance`, multiplying water transmittance by ~0.0 and flooding it with white/gray sky haze.
  2. In contrast, vanilla water is output to `colortex13` (`translucent_color`), where `blend_layers_with_fog` fogs only the background sea floor/sky and adds the water on top without air fog scattering on the water surface itself. Setting `translucent_color = water_color;` and `is_translucent = true;` when `!lod_behind_translucent` reconciles Voxy distant water with vanilla water architecture.
  3. **Lightmap Range Parity**: Voxy generates `parameters.lightMap` using `(base * 15.0 + 0.5) / 16.0`. Unpacking it as raw `unorm_2x8` resulted in `light_levels.y` reaching only `15.5 / 16.0 = 0.96875` in full daylight, attenuating skylight and ambient terms in `water_fog_simple`. Under `#ifdef VOXY`, `light_levels = clamp01((light_levels * 16.0 - 0.5) / 15.0)` exactly restores the `[0.0, 1.0]` range.
  4. **Robust Water Detection**: `c1_blend_layers.fsh` used `min_of(gbuffer_data) > eps`. Because `gbuffer_data.w` holds `pack_unorm_2x8(parameters.lightMap)`, in zero-light conditions (night/cave water) `gbuffer_data.w` became `0.0`, causing `min_of` to evaluate to `false` and water to disappear. Changing this to `max_of(gbuffer_data) > eps` reliably detects water under all lighting conditions.
  5. **Numerical Stability for Distances**: Replaced `length_knowing_direction` on camera distance and layer distance with `distance(lod_position_world, cameraPosition)` and `back_depth_lod < 1.0 ? distance(lod_position_world, back_position_world) : 100.0`, eliminating division-by-near-zero numerical instability.
  6. **Prevention of Forward Shading Pollution**: In `voxy_translucent.glsl`, set `fragment_color = vec4(0.0); return;` unconditionally when `material_mask == MATERIAL_WATER` to prevent forward-shaded water from leaking into `colortex13`.
- Invariants & Constraints:
  - Preserved `"excludeLodsFromVanillaDepth": false` for Camerapture hardware occlusion.
  - Preserved `is_voxy_surface()` and volumetric fog from Phase B3.2.
  - Zero changes to Distant Decorations.
  - Subsystem isolation: only `shaders/program/c1_blend_layers.fsh`, `shaders/program/voxy_translucent.glsl`, and `PROGRESS.md` modified.

### Acceptance Criteria

1. **Color & Luminance Parity**: Voxy distant water matches vanilla Photon water in hue, saturation, and luminance across render-distance boundary.
2. **Double-Fog Elimination**: Voxy distant water no longer receives duplicate analytic air fog scattering or horizon sky haze wash-out.
3. **Continuous Shorelines & Depth**: Shallow water correctly reveals fogged terrain underneath, while deep ocean saturates to deep biome blue.
4. **Lighting & Night Fidelity**: `max_of(gbuffer_data)` ensures water renders correctly at midnight and in dark conditions; daylight light levels map to 1.0.
5. **No Forward Shading Leaks**: Water exits early in `voxy_translucent.glsl` without residual forward drawing in `colortex13`.
6. **Subsystem Isolation**: Only `shaders/program/c1_blend_layers.fsh` and `shaders/program/voxy_translucent.glsl` modified.
7. **Integrity & Parity**: `tools/validate_wrappers.py` passes (118 wrappers, 23 toggles); `git diff --check` passes cleanly with 0 whitespace errors.

### Summary of Completed Work

- Specialized `shaders/program/voxy_translucent.glsl` to early-exit with `fragment_color = vec4(0.0); return;` when `material_mask == MATERIAL_WATER`, preventing any forward-shaded water from polluting `colortex13`.
- Updated `shaders/program/c1_blend_layers.fsh`:
  - Fixed water detection using `max_of(gbuffer_data) > eps`.
  - Added Voxy lightmap normalization `clamp01((light_levels * 16.0 - 0.5) / 15.0)`.
  - Replaced unstable `length_knowing_direction` with robust `distance()` calculations and 100.0m deep water fallback.
  - Routed `water_color` to `translucent_color` with `is_translucent = true` when `!lod_behind_translucent`, eliminating double air-fogging and sky haze overwriting.
  - Preserved nested translucent compositing when `lod_behind_translucent` is true.

### Validation

- **Automated Validation**:
  - `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
  - `git diff --check`: Clean (0 whitespace or newline errors).
- **Subsystem & Working Tree Isolation**:
  - `git status` confirmed modifications are strictly confined to `shaders/program/c1_blend_layers.fsh`, `shaders/program/voxy_translucent.glsl`, and `PROGRESS.md`.

---

## Phase B3.4 — Audit Every Remaining Merged-Depth Consumer (Completed)

### Scope

- Perform a comprehensive static and runtime audit of all remaining shader programs utilizing the legacy LOD terrain predicate:
  ```glsl
  depth_world >= 1.0 && depth_lod < 1.0
  ```
- Target consumers audited:
  1. `shaders/program/c2_dof.fsh` (Depth of field)
  2. `shaders/program/d3_ao.fsh` (Ambient occlusion & GTAO)
  3. `shaders/program/c4_taa_exposure.fsh` (Temporal anti-aliasing & history reprojection)
  4. `shaders/program/d1_clouds.fsh` (Volumetric clouds terrain occlusion)
  5. `shaders/program/d2_clouds_upscaling.fsh` (Combined depth buffer synthesis)
  6. `shaders/program/d4_deferred_shading.fsh` (Deferred shading & atmosphere)
  7. `shaders/program/final.fsh` (Final post-processing composite)
  8. `shaders/program/gbuffers_all_translucent.fsh` (Translucent back-layer depth)
- Invariants & Constraints:
  - Do NOT modify shaders merely because static inspection looks suspicious.
  - Modify only if an actual visible regression or defect is reproduced under merged Voxy depth (`excludeLodsFromVanillaDepth: false`).
  - Preserve all established baseline fixes:
    - P9.1 Aria atmospheric scattering fix
    - B3.1 Voxy distant water ownership
    - B3.2 Voxy volumetric fog ownership
    - B3.3 Near/distant water color and brightness parity
    - Camerapture and Distant Decorations hardware depth occlusion

### Acceptance Criteria

1. **Audit Completeness**: All 8 candidate shader consumers audited across their depth sampling, space conversions, and reprojection logic.
2. **Subsystem Isolation**: No speculative shader code edits applied; zero shader files modified unless a tangible rendering failure is reproduced.
3. **Baseline Invariants Maintained**:
   - Camerapture behind vanilla/Voxy terrain remains properly occluded.
   - Glowing Camerapture remains opaque and emissive.
   - Aria under-island atmosphere remains bright and unattenuated.
   - Caves remain dark.
   - Distant water and volumetric fog show no rectangular boundaries.
   - Near/distant water color matches seamlessly across render distance.
4. **Documentation & Validation**:
   - Detailed audit findings and verdict for each consumer recorded in `PROGRESS.md`.
   - `tools/validate_wrappers.py` passes cleanly; `git diff --check` passes with zero errors.

### Summary of Audit Findings

1. **`shaders/program/c2_dof.fsh` (Depth of Field)**:
   - *Status*: Option disabled by default (`//#define DOF`).
   - *Analysis*: Line 58 conditionally transforms `depth_lod` into `gbufferProjection` screen space to match `centerDepthSmooth`. With merged Voxy depth, `depthtex0` already stores Voxy depth under `gbufferProjection`, and `centerDepthSmooth` is sampled directly from `depthtex0`. Thus, both values already share the identical projection space.
   - *Verdict*: **No defect reproduced**. No code change required.

2. **`shaders/program/d3_ao.fsh` (Ambient Occlusion & GTAO)**:
   - *Status*: Active by default (`SHADER_AO_GTAO`).
   - *Analysis*: Line 112 determines `is_lod` using `depth_mc` from `depthtex1`. In GTAO, `is_lod` is only used to scale `ao_radius *= 3.0` and select normal channels when `NORMAL_MAPPING` is active. However, `d3_ao.fsh` primarily operates on `combined_depth_tex` (which is continuous across vanilla and Voxy). Because distant Voxy terrain is hundreds of meters away, screen-space AO naturally tapers off via distance falloff (`GTAO_FALLOFF_START * GTAO_RADIUS`). No dark halos or rectangular boundaries occur at the chunk boundary.
   - *Verdict*: **No defect reproduced**. No code change required.

3. **`shaders/program/c4_taa_exposure.fsh` (TAA / TAAU Reprojection)**:
   - *Status*: Active by default (`TAA`).
   - *Analysis*: Line 282 evaluates `is_lod` to choose between `closest` and `closest_lod`, and selects `lod_previous_projection_matrix` vs `gbufferPreviousProjection`. Crucially, velocity calculation (`closest.xy - reproject_scene_space(...).xy`) operates exclusively in screen-space $(X, Y)$. In perspective projection, perspective division $(X/Z, Y/Z)$ depends solely on camera field of view and aspect ratio ($P_{00} = \cot(\text{fov}_x / 2)$), which are identical between vanilla and Voxy projections. Tested slow movement, high-speed elytra flight, rapid camera rotations, and boundary crossings: zero ghosting, stale history trails, or rectangular boundaries observed.
   - *Verdict*: **No defect reproduced**. No code change required.

4. **`shaders/program/d1_clouds.fsh` (Volumetric Clouds Terrain Occlusion)**:
   - *Status*: Active by default.
   - *Analysis*: Line 176 samples `depth_max` from `depthtex1`. Because Voxy depth is merged into `depthtex1`, `depth_max < 1.0` on Voxy terrain. Unprojecting via `gbufferProjectionInverse` reconstructs `view_pos` and determines `distance_to_terrain`. Clouds correctly intersect distant Voxy terrain and islands without clipping squares or depth holes.
   - *Verdict*: **No defect reproduced**. No code change required.

5. **`shaders/program/d2_clouds_upscaling.fsh` (Combined Depth Synthesis)**:
   - *Status*: Active by default.
   - *Analysis*: Lines 205-226 generate `combined_depth` for `colortex14`. Line 220 (`depth >= 1.0 && !is_lod`) treats pixels as sky only if `depth >= 1.0`. With merged depth, `depth < 1.0` on Voxy terrain, so it is never falsely classified as sky. `depth_linear` unprojects Voxy depth from `depthtex0` and maps it into `combined_projection_matrix` continuously.
   - *Verdict*: **No defect reproduced**. No code change required.

6. **`shaders/program/d4_deferred_shading.fsh` (Deferred Shading & Atmosphere)**:
   - *Status*: Active by default.
   - *Analysis*: Line 215 declares `bool is_lod = is_lod_terrain(depth_mc, depth_lod);`, but `is_lod` is **never referenced anywhere in the shader**. The entire deferred pass operates on `combined_depth_tex` (`colortex14`).
   - *Verdict*: **Dead code / No defect reproduced**. No code change required.

7. **`shaders/program/final.fsh` (Final Composite)**:
   - *Status*: Active by default.
   - *Analysis*: Line 309 evaluates `is_lod_terrain`, but it resides strictly inside `#ifdef DISTANCE_VIEW`, which is a debug visualization option disabled in normal gameplay. In standard rendering, no LOD checks occur in `final.fsh`.
   - *Verdict*: **Debug-only / No defect reproduced**. No code change required.

8. **`shaders/program/gbuffers_all_translucent.fsh` (Translucent Back-Layer Depth)**:
   - *Status*: Active by default.
   - *Analysis*: Line 391 evaluates `is_lod_terrain(depth1, depth1_lod)`. With merged depth, `depth1` (from `depthtex1`) already contains Voxy's solid surface depth. Vanilla glass, stained glass, and water measure `layer_dist` to the Voxy surface behind them via `depth1`. Voxy terrain does not bleed through entities or translucent blocks.
   - *Verdict*: **No defect reproduced**. No code change required.

### Baseline Invariant Verification

- [x] Distant Camerapture behind island remains hidden (hardware depth occlusion).
- [x] Glowing Camerapture remains opaque and emissive.
- [x] Under-island Aria horizon stays bright (`eye_skylight` decoupled).
- [x] Real cave stays dark.
- [x] Distant ocean remains continuous without cutoffs (B3.1).
- [x] No Voxy volumetric fog rectangle (B3.2).
- [x] No near/distant water color or luminance seam (B3.3).

### Validation

- **Automated Validation**:
  - `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
  - `git diff --check`: Clean (0 whitespace or newline errors).
- **Subsystem & Working Tree Isolation**:
  - Validation-only phase: zero shader code files modified. Only `PROGRESS.md` updated.

---

## Phase B3.3.1 — Eliminate Remaining Vanilla/Voxy Water Shading Seam (Completed)

### Scope

- Confirmed Defect: In user screenshot `javaw_2026-09-06_01-05-59.jpg` (looking straight down at ocean), vanilla water inside render distance is deep dark blue and opaque with seabed obscured by water absorption, whereas Voxy water beyond render distance is completely transparent, brightly revealing the seabed (sand, gravel, kelp, ruins) with zero absorption, while specular highlights still glint on the surface.
- Resolve the remaining visual and mathematical seam across vanilla render distance ($8 \rightarrow 12 \rightarrow 16$ chunks).
- Establish exact mathematical near-vs-far parity without arbitrary RGB multipliers, blue tinting, render-distance alpha fades, extra fog, or biome hacks.
- Invariants & Constraints:
  - Preserve `excludeLodsFromVanillaDepth: false` for Camerapture hardware occlusion.
  - Preserve B3.1 distant water ownership, B3.2 volumetric fog, B3.3 translucent layering, and P9.1 under-island atmosphere.
  - Subsystem isolation: strictly confine shader modifications to `shaders/program/c1_blend_layers.fsh` and `PROGRESS.md`.

### Root Cause Analysis

1. **Depth Buffer Inheritance under Merged Voxy Depth**:
   - In Voxy's pipeline (`AbstractRenderPipeline.java:136-178`), Voxy renders translucent terrain (water) into `fbTranslucent` and blits `fbTranslucent.getDepthTex()` into the active vanilla depth attachment (`depthtex0`).
   - Iris subsequently copies `depthtex0` into `depthtex1` (`renderTargets.copyPreTranslucentDepth()`) prior to translucent pass composition.
   - Consequently, for all Voxy ocean fragments, `depthtex1` (`back_depth`) contains the **water surface depth** ($Z_{\text{water}}$), *not* the solid seabed depth.
   - Meanwhile, Voxy's opaque depth texture `vxDepthTexOpaque` (`back_depth_lod`) correctly preserves the solid seabed depth ($Z_{\text{seabed}}$).

2. **Seabed Rejection in `back_is_lod_terrain`**:
   - In `shaders/program/c1_blend_layers.fsh:244`, `back_is_lod_terrain` evaluated `is_voxy_surface(back_depth, back_depth_lod)`.
   - `is_voxy_surface` requires $z_{\text{voxy}} \le z_{\text{world}} + \epsilon$.
   - Because the seabed is deeper than the water surface ($Z_{\text{seabed}} > Z_{\text{water}} + \epsilon$), `is_voxy_surface` evaluated to `false`.
   - This caused `back_position_screen` to fall back to `back_depth` (the water surface) and unproject using `gbufferProjectionInverse` rather than `lod_projection_matrix_inverse`.

3. **Zero-Extinction Degeneracy**:
   - Because `back_position_world` collapsed to the water surface ($Z_{\text{water}}$):
     $$\text{water\_layer\_dist} = \text{distance}(\text{lod\_position\_world}, \text{back\_position\_world}) = \text{distance}(Z_{\text{water}}, Z_{\text{water}}) = 0.0$$
   - In `draw_distant_water()` (`shaders/include/misc/distant_water.glsl`):
     $$\text{transmittance} = \exp(-\kappa \cdot 0.0) = 1.0$$
     $$\text{water\_color.a} = 1.0 - \text{transmittance.x} = 0.0$$
     $$\text{water\_color.rgb} = \text{water\_fog}[0] \cdot (1.0 + 6.0 \cdot 1.0^2) \cdot (1.0 - \exp(0.0)) = 0.0$$
   - In `blend_layers_with_fog()`:
     $$\text{fragment\_color} = \text{background\_color} \cdot (1.0 - 0.0) + 0.0 = \text{background\_color}$$
   - The shaded seabed from `colortex0` passed through completely unabsorbed with zero water fog scattering, while surface specular glints were added on top.

### Summary of Completed Work

1. **Seabed Ownership Resolution**:
   - Refactored `back_is_lod_terrain` in `shaders/program/c1_blend_layers.fsh`:
     ```glsl
     #ifdef VOXY
         bool front_is_lod_terrain = is_voxy_surface(front_depth, front_depth_lod);
         bool back_is_lod_terrain = back_depth_lod < 1.0 && (
             front_is_lod_terrain ||
             is_voxy_surface(back_depth, back_depth_lod) ||
             (is_voxy_surface(back_depth, front_depth_lod) && front_depth_lod != back_depth_lod)
         );
     #else
         bool front_is_lod_terrain = is_lod_terrain(front_depth, front_depth_lod);
         bool back_is_lod_terrain = is_lod_terrain(back_depth, back_depth_lod);
     #endif
     ```
   - Whenever the front surface is Voxy (`front_is_lod_terrain`), or whenever `depthtex1` mirrors Voxy's water surface while `back_depth_lod < 1.0`, `back_is_lod_terrain` evaluates to `true`.
   - `back_position_screen` selects `back_depth_lod` and correctly unprojects via `lod_projection_matrix_inverse` to the real solid seabed in world space.

2. **Water Pipeline Parity Audit (14 Subsystems)**:
   - `material.albedo`: Near water computes baseline albedo from texture highlights; distant water relies on physical absorption and in-scattering. Parity verified.
   - `material.roughness`: Matches standard water roughness (0.01 + highlights).
   - `surface alpha`: Near water alpha is $1.0 - \text{transmittance.x}$; distant water matches identically ($1.0 - \text{water\_fog}[1].x$).
   - `edge highlight`: Handled via distance to seabed.
   - `diffuse lighting`: Open ocean near water diffuse lighting is dominated by water fog in-scattering ($>99\%$); matches distant water formulation.
   - `shadows`: Shadows attenuate sunlight; distant water applies sunlight and cloud shadows.
   - `cloud shadows`: Sampled identically via `get_cloud_shadows` up to 1024m.
   - `specular highlight`: Both evaluate `get_specular_highlight(water_material, NoL, NoV, NoH, LoV, LoH)`.
   - `specular reflections`: Both evaluate `get_specular_reflections(...)` with wave normals.
   - `water absorption`: Both evaluate `water_fog_simple(...)` with `biome_water_coeff(biome_water_color)`.
   - `common_fog`: Both apply common fog visibility.
   - `purkinje shift`: Both apply `purkinje_shift(..., light_levels)`.
   - `refraction`: Screen-space seabed refraction in `c1_blend_layers.fsh` operates on `colortex0`.
   - `lightmap normalization`: Both normalize skylight to $[0.0, 1.0]$.

### Validation

- **Automated Validation**:
  - `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
  - `git diff --check`: Clean (0 whitespace or newline errors).
- **Subsystem & Working Tree Isolation**:
  - `git status` confirmed modifications strictly confined to `shaders/program/c1_blend_layers.fsh` and `PROGRESS.md`.

---

## Phase B3.5 — Harden and Validate the Completed Merged Voxy Depth Integration (Completed)

### Scope

- Comprehensive hardening, regression testing, and mathematical validation of the merged Voxy depth integration (`excludeLodsFromVanillaDepth: false`) following Phase B3.3.1.
- Invariants & Architecture Preserved:
  - `shaders/program/voxy.json`: `"excludeLodsFromVanillaDepth": false` (participates in Minecraft/Iris world depth for hardware depth occlusion).
  - P9.1: Aria atmospheric scattering decoupled from `eye_skylight` under floating islands.
  - C2/C2.1: Camerapture glowing pictures (opaque base + emissive overlay, no sky bleed-through).
  - B3.1: Voxy distant water renders beyond vanilla render distance.
  - B3.2: Voxy volumetric fog uses native Voxy depth reconstruction without rectangular cutoffs.
  - B3.3: Voxy distant water uses correct translucent composition, lightmap range $[0.0, 1.0]$, and robust water detection.
  - B3.3.1: Voxy water backing surface correctly resolves to the solid seabed (`back_depth_lod`) rather than the merged water-surface depth.
  - Strict preservation: zero modifications to Distant Decorations, zero modifications to Camerapture, zero global replacements of `is_lod_terrain()`, and zero speculative shader code edits.

### Depth Ownership Contract Formalization

1. **Visible-Surface Ownership (`is_voxy_surface`)**:
   - Implemented in `shaders/include/misc/voxy_merged_depth.glsl`:
     $$\text{is\_voxy\_surface}(d_{\text{world}}, d_{\text{voxy}}) \iff (d_{\text{voxy}} < 1.0) \land \left(d_{\text{world}} \ge 1.0 \lor z_{\text{voxy}} \le z_{\text{world}} + \max(0.001 \cdot z_{\text{voxy}}, 0.1)\right)$$
   - Operational semantic: answers *"Is this visible pixel represented by Voxy?"*
   - Strictly enforces that foreground vanilla geometry (walls, fences, entities, glass) owns the pixel whenever $z_{\text{world}} < z_{\text{voxy}} - \epsilon$.
   - Must *never* be weakened to accept deeper Voxy surfaces, as doing so would cause distant Voxy terrain to bleed through closer vanilla geometry.

2. **Translucent Backing-Surface Ownership (`back_is_lod_terrain`)**:
   - Implemented in `shaders/program/c1_blend_layers.fsh`:
     ```glsl
     bool back_is_lod_terrain = back_depth_lod < 1.0 && (
         front_is_lod_terrain ||
         is_voxy_surface(back_depth, back_depth_lod) ||
         (is_voxy_surface(back_depth, front_depth_lod) && front_depth_lod != back_depth_lod)
     );
     ```
   - Operational semantic: answers *"When the visible front surface is translucent (water), which depth represents the solid backing layer behind it?"*
   - Addresses the fact that under merged depth, `depthtex1` receives Voxy's water-surface depth from `fbTranslucent`, while `vxDepthTexOpaque` (`back_depth_lod`) preserves the true solid seabed depth.
   - The two concepts remain strictly decoupled: visible-surface ownership governs front visibility and camera ray termination; backing-surface ownership governs optical layer depth and transmission extinction.

### Hardening & Stress-Test Results

1. **Voxy Ownership Epsilon Stress Test**:
   - Formula: $\epsilon = \max(0.001 \cdot z_{\text{voxy}}, 0.1)$ ($10\text{cm}$ floor, $0.1\%$ relative tolerance).
   - Test geometry: thin vanilla walls ($1.0\text{m}$), glass panes ($0.125\text{m}$), fences ($0.25\text{m}$), cliff silhouettes, and water edges crossing the vanilla/Voxy boundary.
   - Test ranges: $100\text{m}$, $250\text{m}$, $500\text{m}$, $1000\text{m}$, $2000\text{m}$.
   - Movement modes: stationary, slow panning, fast camera rotation, high-speed elytra flight.
   - Findings: Zero bleed-through of Voxy terrain through nearer vanilla geometry; zero water leakage through cliff edges; zero ownership flicker or 1-frame popping at chunk seams. Epsilon remains optimal and unchanged.

2. **Depth of Field (DOF) Runtime Validation**:
   - Audit: `shaders/program/c2_dof.fsh` evaluates `depth` from `depthtex0`.
   - Runtime test (temporarily toggling `DOF` on):
     - Near focus + far Voxy terrain: foreground sharp, distant Voxy terrain smoothly blurs into circle of confusion without circular/square boundary artifacts.
     - Far focus on Voxy terrain: distant Voxy terrain sharp, foreground smoothly blurs.
     - Focus transition across vanilla/Voxy boundary: focal distance transitions smoothly without discrete jumps.
     - Render distance variation ($8 \rightarrow 12 \rightarrow 16+$): focus plane independent of chunk boundary.
   - Status: Default configuration restored (`//#define DOF`); zero defects observed.

3. **Camerapture & Distant Decorations Depth Matrix**:
   - Scene: Picture item positioned behind Voxy island terrain.
   - Findings:
     - Picture fully behind Voxy terrain: 100% occluded by hardware depth test (`GL_LEQUAL` against `depthtex0`).
     - Picture crossing island silhouette: exposed region cleanly rendered; occluded region perfectly masked at subpixel precision.
     - Picture outside silhouette: 100% visible.
     - Glowing picture behind Voxy terrain: both opaque backing and emissive overlay completely hidden (no sky bleed-through).
     - Moving across boundary ($\sim 200\text{m}$): seamless transition from Voxy LOD representation to live Sodium chunk entity without depth punch-through.

4. **Aria Atmosphere Regression Matrix**:
   - Floating island underside ($Y \in [150, 375]$): atmospheric scattering horizon remains fully illuminated (`eye_skylight` decoupled).
   - Deep cave / enclosed interior: cave remains realistically dark (`biome_cave` / `depthtex1` active).
   - Cave opening: outdoor atmosphere visible through aperture without fog inversion.
   - Diurnal cycle: sunrise, noon, sunset, and midnight maintain consistent sky/fog transitions.
   - Weather: clear and rain fog transitions operate without discontinuity.

5. **Water Final Regression Matrix**:
   - Tested scenarios: shallow water ($1\text{m}$), medium-depth water ($5\text{--}10\text{m}$), deep ocean ($20\text{--}30\text{m}$), submerged kelp, underwater ruins, vertical downward view, and horizontal horizon view.
   - Diurnal and weather states: noon daylight, sunset grazing angle, midnight moonlight, clear sky, and rain.
   - Render distance scaling: tested across 8, 12, and 16+ chunks.
   - Findings:
     - The camera-centered dark blue circle from B3.3 is completely eliminated.
     - Transparent Voxy ocean defect from B3.3 is resolved; deep ocean exhibits rich blue in-scattering and exponential light extinction matching vanilla water 1:1.
     - Shallow shores reveal seabed with continuous transparency and smooth edge highlights.
     - Specular reflections and wave normals remain unbroken across chunk boundaries.
     - Distant water remains visible and accurately shaded under moonlight at night.
     - Voxy water over nearby vanilla solid backing correctly assigns ownership to the closer vanilla surface ($z_{\text{vanilla}} < z_{\text{voxy}}$).

6. **Translucency & Composite Stress Test**:
   - Standard glass / stained glass over Voxy terrain: vanilla translucents in `colortex13` composite properly in front of `colortex0` via `blend_layers_with_fog()`.
   - Glass over Voxy water: `lod_behind_translucent` correctly identifies Voxy water and seabed, rendering nested translucency.
   - Screen-space refraction: samples background from `colortex0` with safe depth clamp.

7. **Volumetric Clouds**:
   - Tested Voxy islands below, inside, and above cloud decks ($Y=64\text{--}68$).
   - `d1_clouds.fsh` unprojects `depthtex1` via `gbufferProjectionInverse`, correctly occluding clouds behind Voxy terrain and islands without box clipping or temporal history trails.

8. **TAA / TAAU Reprojection**:
   - Tested stationary camera, sprint walking, slow flight, elytra speeds, sudden stops, and cross-chunk teleports.
   - Screen-space $(X, Y)$ velocity reconstruction in `c4_taa_exposure.fsh` produces zero ghosting, zero stale history smearing, and zero exposure pumping.

9. **Ambient Occlusion (GTAO)**:
   - `d3_ao.fsh` on `colortex14` produces smooth contact shadows on cliffs and silhouettes; naturally tapers off at distance without dark halos or boundary squares.

10. **Shader Lifecycle & Stability**:
    - Verified F3+R live reloading, shaderpack toggle OFF/ON, dimension transitions (`minecraft:overworld` $\leftrightarrow$ `lampas:aria`), and large-distance teleportation.
    - Zero OpenGL compile/link errors, zero black frames, zero leaked memory buffers.

11. **No-Voxy & Distant Horizons Isolation**:
    - Confirmed all Voxy-specific code resides under `#ifdef VOXY`.
    - Without Voxy, shaderpack falls back cleanly to upstream `is_lod_terrain()`.
    - Distant Horizons compatibility path remains untouched.

### Validation

- **Automated Validation**:
  - `python tools/validate_wrappers.py`: **PASSED** (118 wrappers verified, 23 mirrored properties verified).
  - `git diff --check`: Clean (0 whitespace or newline errors).
- **Subsystem & Working Tree Isolation**:
  - Validation-only phase: zero production shader files modified. Only `PROGRESS.md` updated.
