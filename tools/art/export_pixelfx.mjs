// Offline exporter for the registered Godot cells. Node 18+ and a PixelFX checkout.
import { mkdirSync, writeFileSync } from "node:fs";
import { resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const checkout = process.argv[2];
if (!checkout) throw new Error("usage: node tools/art/export_pixelfx.mjs <pixelfx-checkout> [output-dir]");
const fromPixelFx = (path) => import(pathToFileURL(resolve(checkout, path)).href);
const [{ hex }, { renderFrames, contactSheet }, { encodePNG }] = await Promise.all([
  fromPixelFx("src/core/index.js"),
  fromPixelFx("tools/lib/fxlib.mjs"),
  fromPixelFx("tools/lib/png.mjs"),
]);

const output = resolve(process.argv[3] ?? fileURLToPath(new URL("../../art/original/effects/", import.meta.url)));
const size = 64;
const margin = 8;
const ink = hex("#101e2c");
const white = hex("#fffbed");
const warm = ["#563038", "#a94f2a", "#ef802b", "#ffb746", "#ffe193", "#fff3cd"].map(hex);
const cool = ["#183e53", "#23667b", "#249cb4", "#42d4df", "#8df3ec", "#d6ffff"].map(hex);
const steel = ["#243747", "#3d5363", "#56727a", "#7d9b9b", "#afc5bb"].map(hex);
const gray = ["#303030", "#767676", "#b7b7b7", "#f9f9f9"].map(hex);

// Local geometry starts at the contact point. Angles are clockwise from +X.
function facet(p, points, x, y, angle, scale, color) {
  const c = Math.cos(angle) * scale;
  const s = Math.sin(angle) * scale;
  p.poly(points.map(([a, b]) => [x + a * c - b * s, y + a * s + b * c]), color);
}

const diamond = [[-1, 0], [0, -1], [1, 0], [0, 1]];
const chip = [[-1, 0], [-0.2, -0.65], [1, -0.25], [0.45, 0.46], [-0.35, 0.64]];
const lobe = [[-1, -0.1], [-0.74, -0.68], [-0.14, -1], [0.56, -0.82], [0.97, -0.3], [0.84, 0.48], [0.27, 0.9], [-0.51, 0.8]];
const chevron = [[-1, -0.9], [0.22, -0.45], [1, 0], [0.22, 0.45], [-1, 0.9], [-0.58, 0], [-0.93, -0.39]];

function shard(p, angle, distance, length, width, edge, lit) {
  const x = Math.cos(angle) * distance;
  const y = Math.sin(angle) * distance;
  facet(p, [[-length * 0.4, 0], [-length * 0.1, -width], [length, -width * 0.2], [length * 0.35, width]], x, y, angle, 1, edge);
  facet(p, [[-length * 0.15, 0], [0, -width * 0.62], [length * 0.73, -width * 0.13], [length * 0.22, width * 0.32]], x, y, angle, 1, lit);
}

function parry(p, frame) {
  // The game supplies the long radial rays. This cell resolves the contact and the two short arcs.
  if (frame < 2) {
    for (const angle of [0, 1.57, 3.14, 4.71]) {
      shard(p, angle, 3, frame === 0 ? 8 : 13, frame === 0 ? 3.3 : 2.6, cool[2], cool[5]);
    }
    facet(p, diamond, 0, 0, 0, frame === 0 ? 7 : 5, white);
  }
  if (frame === 0) return;
  for (const angle of [-0.48, Math.PI - 0.48]) {
    const radius = [0, 13, 21, 24][frame];
    const span = [0, 0.95, 0.82, 0.31][frame];
    p.arc(0, 0, radius, frame === 1 ? 3 : 2, angle, angle + span, cool[frame === 3 ? 2 : 3]);
    if (frame < 3) p.arc(0, 0, radius - 1, 1, angle + 0.12, angle + span - 0.12, cool[5]);
  }
}

function hit(p, frame) {
  // A compact impact with a directional spray. The blast and metal debris are drawn by the game.
  if (frame < 2) {
    facet(p, lobe, 1, 0, -0.2, frame === 0 ? 9 : 13, warm[1]);
    facet(p, lobe, 0, -1, -0.2, frame === 0 ? 7 : 9, warm[4]);
    facet(p, lobe, -1, -1, -0.3, frame === 0 ? 5 : 4, white);
  }
  for (const [i, angle] of [-0.56, 0.28, 0.95, 2.81, 3.97].entries()) {
    if (frame === 3 && i % 2 === 1) continue;
    const travel = (i < 3 ? 1 : 0.74) * [7, 12, 17, 21][frame];
    facet(p, chip, Math.cos(angle) * travel, Math.sin(angle) * travel, angle + frame * 0.45,
      [3.2, 4, 3.5, 1.8][frame] * (i % 2 ? 0.75 : 1), warm[frame === 3 ? 2 : 3]);
  }
}

function intercept(p, frame) {
  for (const [i, angle] of [-0.72, 0.72, 2.42, 3.86].entries()) {
    const distance = [3, 11, 17, 22][frame];
    facet(p, chevron, Math.cos(angle) * distance, Math.sin(angle) * distance, angle,
      [6, 8, 5, 3][frame], i % 2 ? cool[2] : warm[1]);
    if (frame < 3) {
      facet(p, chevron, Math.cos(angle) * (distance - 1), Math.sin(angle) * (distance - 1), angle,
        [5, 6, 3.5][frame], i % 2 ? cool[4] : warm[5]);
    }
  }
  if (frame < 2) facet(p, diamond, 0, 0, 0, frame === 0 ? 7 : 3.5, white);
}

function deflect(p, frame) {
  const x = [-3, 1, 5, 9][frame];
  const radius = [15, 22, 25, 26][frame];
  const span = [0.72, 0.79, 0.65, 0.43][frame];
  // Front shield crescent, aligned with the reflected shot.
  p.arc(x - 10, 0, radius, [6, 8, 4, 2][frame], -span, span, cool[1]);
  p.arc(x - 10, 0, radius - 1, [3, 4, 2, 1][frame], -span * 0.8, span * 0.75, cool[frame === 3 ? 3 : 4]);
  if (frame < 2) p.arc(x - 10, 0, radius - 2, 1, -span * 0.5, span * 0.3, cool[5]);
  if (frame < 3) {
    facet(p, chip, x + 11, -9 - frame * 3, -0.4, 2.6, warm[4]);
    facet(p, chip, x + 5, 10 + frame * 4, 0.5, 2.1, cool[4]);
  }
}

const blastLobes = [[-2.9, 1.0, 0.99], [-1.97, 0.83, 0.86], [-1.02, 1.06, 1.03],
  [-0.19, 0.96, 0.82], [0.63, 1.0, 1.1], [1.67, 0.83, 0.9], [2.49, 0.98, 0.74]];
const rupture = [[-0.92, -0.24], [-0.33, -0.82], [0.79, -0.96], [1, 0.09],
  [0.63, 0.74], [-0.4, 0.98], [0.15, 0.21], [-0.32, -0.13]];

function blast(p, frame, palette) {
  if (frame < 4) {
    const radius = [6, 12, 16, 19][frame];
    const scale = [5, 9.7, 11, 8][frame];
    const silhouette = frame === 3 ? rupture : lobe;
    for (const [angle, distance, mass] of blastLobes) {
      const x = Math.cos(angle) * radius * distance;
      const y = Math.sin(angle) * radius * distance;
      facet(p, silhouette, x, y, angle, scale * mass, palette[0]);
    }
    if (frame < 3) facet(p, lobe, 0, 0, 0, radius + 1, palette[1]);
    for (const [i, [angle, distance, mass]] of blastLobes.entries()) {
      const r = radius * distance;
      const x = Math.cos(angle) * r;
      const y = Math.sin(angle) * r;
      facet(p, silhouette, x - 1, y - 1, angle, (scale - 1.35) * mass, palette[frame === 3 ? 1 : 2]);
      if (frame < 3 || i % 2 === 0) {
        facet(p, silhouette, x * 0.91 - 1, y * 0.91 - 1.5, angle, scale * mass * 0.56, palette[frame === 3 ? 2 : 4]);
      }
    }
    if (frame < 3) {
      facet(p, rupture, -1, -1, -0.3, [8, 12, 10][frame], palette[3]);
      facet(p, rupture, -2, -2, -0.4, [6, 9, 5][frame], frame === 0 ? white : palette[5]);
    }
    return;
  }
  for (const [i, [angle, distance, mass]] of blastLobes.entries()) {
    if (frame === 5 && i % 2 !== 0) continue;
    const r = (frame === 4 ? 22 : 25) * distance;
    const x = Math.cos(angle) * r;
    const y = Math.sin(angle) * r;
    facet(p, chip, x, y, angle + frame, (frame === 4 ? 5.7 : 3.5) * mass, steel[0]);
    facet(p, chip, x - 1.5, y - 1.3, angle + frame, (frame === 4 ? 3.7 : 2) * mass, steel[frame === 4 ? 2 : 1]);
    if (frame === 4 && i % 3 !== 0) facet(p, diamond, x * 0.78, y * 0.78, angle, 2.6, palette[3]);
  }
}

function shockwave(p, frame, palette) {
  // Sample around the half-pixel pivot so the first three frames have perfect reflection symmetry.
  const radius = [6.5, 12.5, 21.5, 26.5, 26.5, 26.5][frame];
  const inner = radius - [2.5, 4.5, 6.5, 5, 3, 2][frame];
  for (let y = -27; y < 27; y++) {
    for (let x = -27; x < 27; x++) {
      const r = Math.hypot(x + 0.5, y + 0.5);
      if (r > radius || r < inner) continue;
      const angle = Math.atan2(Math.abs(y + 0.5), Math.abs(x + 0.5));
      const axis = Math.min(angle, Math.PI / 2 - angle);
      if (frame === 3 && axis < 0.15) continue;
      if (frame === 4 && (axis < 0.23 || axis > 0.61)) continue;
      if (frame === 5 && (angle > 0.53 || angle < 0.28)) continue;
      const color = r > radius - 1 ? ink : r < inner + 1.2 && frame < 4 ? palette[5] : palette[frame < 4 ? 3 : 2];
      p.dot(x, y, color);
    }
  }
}

function charge(p, frame) {
  for (const angle of [0.785, 2.356, 3.927, 5.498]) {
    const r = [19, 15, 11, 17][frame];
    const x = Math.cos(angle) * r;
    const y = Math.sin(angle) * r;
    facet(p, chevron, x, y, angle + Math.PI, [4.2, 4.7, 4.5, 5][frame], gray[0]);
    facet(p, chevron, x * 0.96, y * 0.96, angle + Math.PI, [2.6, 3.2, 3.4, 3.9][frame], gray[frame < 2 ? 2 : 3]);
  }
}

function pickup(p, frame) {
  const scale = [5, 8, 5, 3.5][frame];
  facet(p, diamond, 0, 0, 0, scale + 1.5, cool[1]);
  facet(p, diamond, 0, 0, 0, scale, cool[3]);
  facet(p, diamond, -0.5, -1, 0, scale * 0.62, cool[5]);
  for (const angle of [-1.57, 0, 1.57, 3.14]) {
    const r = [8, 11, 14, 17][frame];
    p.dot(Math.cos(angle) * r, Math.sin(angle) * r, cool[frame === 3 ? 2 : 4]);
  }
}

function smoke(p, frame) {
  // A muted, separating wake that stays behind the brightest combat signals.
  for (const [i, [x, y, mass]] of [[-8, 4, 0.8], [3, -4, 1.1], [9, 6, 0.72], [-6, -7, 0.6]].entries()) {
    if (frame === 3 && i % 2 === 0) continue;
    const px = x * (0.65 + frame * 0.48);
    const py = y * (0.63 + frame * 0.48) - frame * 1.5;
    const scale = [8, 10, 8, 5][frame] * mass;
    facet(p, lobe, px, py, i * 1.2, scale, steel[0]);
    facet(p, lobe, px - 1.3, py - 1.6, i * 1.2, scale * 0.69, steel[frame === 3 ? 1 : 2]);
    if (frame < 2) facet(p, chip, px - 2, py - 3, i * 0.6, scale * 0.39, steel[3]);
  }
}

const families = [
  ["hit", 4, hit], ["parry", 4, parry], ["intercept", 4, intercept], ["deflect", 4, deflect],
  ["fire", 6, (p, frame) => blast(p, frame, warm)],
  ["shock", 6, (p, frame) => shockwave(p, frame, warm)],
  ["sync", 6, (p, frame) => shockwave(p, frame, cool)],
  ["charge", 4, charge], ["pickup", 4, pickup], ["smoke", 4, smoke],
  ["fire_cyan", 6, (p, frame) => blast(p, frame, cool)],
];

mkdirSync(output, { recursive: true });
const preview = process.env.PARRY_PIXELFX_PREVIEW;
if (preview) mkdirSync(preview, { recursive: true });
for (const [name, count, drawFrame] of families) {
  const fps = 30;
  const id = "parry-pierce/" + name;
  const meta = { name, size: [size, size], origin: [size / 2, size / 2], fps,
    duration: count / fps, loop: false, bg: "dark", options: {} };
  const draw = (p, time) => {
    const frame = Math.round(time * fps);
    if (frame < count) drawFrame(p, frame);
  };
  const fx = { id, meta, mod: { meta, draw } };
  // Render beyond the game cell so the exporter can detect clipping before it crops.
  const render = renderFrames(fx, { actor: false, margin });
  if (render.frames[count].clear.some((value, i) => i % 4 === 3 && value !== 0)) {
    throw new Error(id + " has pixels after its last frame");
  }
  for (let i = 0; i < count; i++) {
    const { clear } = render.frames[i];
    const cell = new Uint8ClampedArray(size * size * 4);
    let visible = 0;
    for (let y = 0; y < render.h; y++) {
      for (let x = 0; x < render.w; x++) {
        const offset = (y * render.w + x) * 4;
        const alpha = clear[offset + 3];
        if (!alpha) continue;
        const cx = x - margin;
        const cy = y - margin;
        if (alpha !== 255 || cx <= 0 || cx >= size - 1 || cy <= 0 || cy >= size - 1) {
          throw new Error(`${id} frame ${i} has a soft edge or reaches the cell boundary at ${x},${y}`);
        }
        cell.set(clear.subarray(offset, offset + 4), (cy * size + cx) * 4);
        visible++;
      }
    }
    if (!visible || visible >= 2400) throw new Error(`${id} frame ${i}: invalid coverage ${visible}`);
    writeFileSync(resolve(output, `${name}_${i}.png`), encodePNG(size, size, cell));
  }
  if (preview) writeFileSync(resolve(preview, name + ".png"), contactSheet(fx, render, { zoom: 2 }));
  console.log(`${name}: ${count} cells`);
}
