// Phase 3 외곽선 없는 저대비 도트 배경 4구역 생성기 → art/pixel/bg_{storm,ruins,orbit,reactor}.png
// 실행: node tools/art/pixel/export_bg.js
// 원칙: 검은 외곽선 0, Bayer 4x4 디더링, 명도 10~28% 엄수, 원경 스케일 기준물(작은 창문·교각·적란운·행성)
const fs = require('fs'), path = require('path'), X = require('./pix.js');

const ROOT = path.resolve(__dirname, '../../..');
const OUT = path.join(ROOT, 'art/pixel');
fs.mkdirSync(OUT, { recursive: true });

const W = 960, H = 540;
const BAYER = [
	[0, 8, 2, 10],
	[12, 4, 14, 6],
	[3, 11, 1, 9],
	[15, 7, 13, 5],
];
const bayer = (x, y) => (BAYER[y & 3][x & 3] + 0.5) / 16.0;
const hex = s => [parseInt(s.slice(1, 3), 16), parseInt(s.slice(3, 5), 16), parseInt(s.slice(5, 7), 16)];
const hash = (a, b = 0) => {
	let n = Math.imul(a | 0, 374761393) + Math.imul(b | 0, 668265263);
	n = Math.imul(n ^ (n >>> 13), 1274126177);
	return ((n ^ (n >>> 16)) >>> 0) / 4294967296;
};
const vnoise = (x, y, s) => {
	const xi = Math.floor(x), yi = Math.floor(y);
	const fx = x - xi, fy = y - yi;
	const u = fx * fx * (3 - 2 * fx), v = fy * fy * (3 - 2 * fy);
	const a = hash(xi + s * 97, yi + s * 31);
	const b = hash(xi + 1 + s * 97, yi + s * 31);
	const c = hash(xi + s * 97, yi + 1 + s * 31);
	const d = hash(xi + 1 + s * 97, yi + 1 + s * 31);
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v;
};
const fbm = (x, y, s, oct = 4) => {
	let v = 0, amp = 0.5, f = 1;
	for (let i = 0; i < oct; i++) { v += vnoise(x * f, y * f, s + i * 19) * amp; f *= 2; amp *= 0.5; }
	return v;
};

function makeBuf() { return new Uint8Array(W * H * 4); }
function setPx(buf, x, y, rgb, a = 255) {
	x = x | 0; y = y | 0;
	if (x < 0 || x >= W || y < 0 || y >= H) return;
	const i = (y * W + x) * 4;
	if (a >= 255) { buf[i] = rgb[0]; buf[i + 1] = rgb[1]; buf[i + 2] = rgb[2]; buf[i + 3] = 255; }
	else {
		const k = a / 255;
		buf[i] = Math.round(buf[i] * (1 - k) + rgb[0] * k);
		buf[i + 1] = Math.round(buf[i + 1] * (1 - k) + rgb[1] * k);
		buf[i + 2] = Math.round(buf[i + 2] * (1 - k) + rgb[2] * k);
		buf[i + 3] = 255;
	}
}
function fillRect(buf, x0, y0, w, h, rgb) {
	const xa = Math.max(0, x0 | 0), xb = Math.min(W, (x0 + w) | 0);
	const ya = Math.max(0, y0 | 0), yb = Math.min(H, (y0 + h) | 0);
	for (let y = ya; y < yb; y++) for (let x = xa; x < xb; x++) setPx(buf, x, y, rgb);
}
function ditherRamp(buf, x, y, t, ramp) {
	const clamped = Math.max(0, Math.min(0.9999, t));
	const pos = clamped * (ramp.length - 1);
	const i = Math.floor(pos);
	const frac = pos - i;
	const idx = frac > bayer(x, y) ? Math.min(ramp.length - 1, i + 1) : i;
	setPx(buf, x, y, ramp[idx]);
}

function paintCloudBank(buf, puffs, baseY, colRim, colMid, colDeep) {
	const mask = new Uint8Array(W * H);
	const rimVal = new Float32Array(W * H);
	for (let y = baseY; y < H; y++) {
		const row = y * W;
		for (let x = 0; x < W; x++) mask[row + x] = 1;
	}
	for (const [cx, cy, rx, ry] of puffs) {
		const x0 = Math.max(0, Math.floor(cx - rx)), x1 = Math.min(W - 1, Math.ceil(cx + rx));
		const y0 = Math.max(0, Math.floor(cy - ry)), y1 = Math.min(H - 1, Math.ceil(cy + ry));
		for (let y = y0; y <= y1; y++) {
			const dy = (y - cy) / ry;
			const row = y * W;
			for (let x = x0; x <= x1; x++) {
				const dx = (x - cx) / rx;
				const d2 = dx * dx + dy * dy;
				if (d2 <= 1.0) {
					mask[row + x] = 1;
					const topLight = Math.max(0, -dy * 0.85 - dx * 0.25) * (0.45 + 0.55 * Math.sqrt(d2));
					if (topLight > rimVal[row + x]) rimVal[row + x] = topLight;
				}
			}
		}
	}
	for (let y = 0; y < H; y++) {
		const row = y * W;
		for (let x = 0; x < W; x++) {
			if (!mask[row + x]) continue;
			const edgeUp = (y > 3 && !mask[(y - 4) * W + x]) ? 1.0 : ((y > 8 && !mask[(y - 9) * W + x]) ? 0.55 : 0.0);
			const n = fbm(x / 48, y / 38, 41, 3);
			const light = Math.max(rimVal[row + x] * 0.72, edgeUp * 0.92) + (n - 0.5) * 0.22 - Math.max(0, (y - baseY) / 140) * 0.55;
			if (light > 0.62 && (light - 0.52) * 2.2 > bayer(x, y)) setPx(buf, x, y, colRim);
			else if (light > 0.28 && (light - 0.18) * 1.8 > bayer(x, y)) setPx(buf, x, y, colMid);
			else setPx(buf, x, y, colDeep);
		}
	}
}

// ═══ 3A. 폭풍권 성층권 하늘 (7. 강철 새) ═════════════════════
function genStorm() {
	const buf = makeBuf();
	const sky = ['#0e1020', '#161428', '#22182e', '#321e32', '#472535', '#5e3139'].map(hex);
	for (let y = 0; y < H; y++) {
		const t = Math.pow(y / H, 1.15);
		for (let x = 0; x < W; x++) {
			const wave = (fbm(x / 180, y / 120, 11, 3) - 0.5) * 0.07;
			ditherRamp(buf, x, y, t + wave, sky);
		}
	}
	for (let y = 45; y < 145; y++) {
		for (let x = 0; x < W; x++) {
			const streak = fbm(x / 150, y / 14, 71, 3);
			if (streak > 0.58 && (streak - 0.58) * 1.8 > bayer(x, y)) setPx(buf, x, y, hex('#3a253a'));
		}
	}
	for (let y = 60; y < 290; y++) {
		for (let x = 600; x < 850; x++) {
			const d = Math.hypot((x - 730) / 110, (y - 180) / 100);
			if (d < 1.0 && (1 - d) * 0.35 > bayer(x, y)) setPx(buf, x, y, hex('#584468'), 85);
		}
	}
	let lx = 735;
	for (let ly = 115; ly < 265; ly++) {
		if (ly % 11 === 0) lx += (hash(ly, 9) > 0.45 ? 3 : -4);
		setPx(buf, lx, ly, hex('#84749c'), 130);
		setPx(buf, lx + 1, ly, hex('#5e4d74'), 90);
	}
	const farPuffs = [];
	for (let i = 0; i < 28; i++) {
		const cx = i * 38 - 20 + (hash(i, 1) - 0.5) * 18;
		const tower = (i % 7 === 2 || i % 7 === 5) ? 72 : 24;
		const cy = 285 - tower * hash(i, 2) - hash(i, 3) * 35;
		const r = 34 + hash(i, 4) * 38;
		farPuffs.push([cx, cy, r * 1.15, r * 0.92]);
	}
	paintCloudBank(buf, farPuffs, 305, hex('#6c3b40'), hex('#3d2538'), hex('#29192c'));
	for (const [tx, tw, ty] of [[140, 16, 195], [765, 20, 175], [848, 12, 220]]) {
		fillRect(buf, tx, ty, tw, H - ty, hex('#1f1526'));
		fillRect(buf, tx + (tw >> 1) - 1, ty - 26, 3, 26, hex('#1f1526'));
		fillRect(buf, tx, ty, 2, H - ty, hex('#422736'));
		setPx(buf, tx + (tw >> 1), ty - 27, hex('#a84d3a'));
		for (let wy = ty + 16; wy < ty + 88; wy += 12) {
			if (hash(tx, wy) > 0.45) setPx(buf, tx + 4, wy, hex('#7d4138'));
		}
	}
	const midPuffs = [];
	for (let i = 0; i < 30; i++) {
		const cx = i * 35 - 15 + (hash(i, 11) - 0.5) * 16;
		const cy = 372 - hash(i, 12) * 48;
		const r = 30 + hash(i, 13) * 32;
		midPuffs.push([cx, cy, r * 1.25, r * 0.85]);
	}
	paintCloudBank(buf, midPuffs, 388, hex('#522f3c'), hex('#2b1d31'), hex('#1b1324'));
	const lowPuffs = [];
	for (let i = 0; i < 32; i++) {
		const cx = i * 33 - 10 + (hash(i, 21) - 0.5) * 14;
		const cy = 468 - hash(i, 22) * 34;
		const r = 28 + hash(i, 23) * 26;
		lowPuffs.push([cx, cy, r * 1.3, r * 0.78]);
	}
	paintCloudBank(buf, lowPuffs, 480, hex('#3e2534'), hex('#1d1526'), hex('#110d19'));
	for (let i = 0; i < 80; i++) {
		const rx = Math.floor(hash(i, 77) * W);
		const ry = Math.floor(hash(i, 88) * (H - 80));
		const len = 10 + Math.floor(hash(i, 99) * 16);
		for (let k = 0; k < len; k++) setPx(buf, rx + k, ry + (k >> 3), hex('#584462'), 45);
	}
	X.png(path.join(OUT, 'bg_storm.png'), W, H, buf);
}

// ═══ 3B. 용암 산업 폐허 (1.관측자 · 2.탄막 요새 · 3.크라켄) ═══
function genRuins() {
	const buf = makeBuf();
	const sky = ['#10141e', '#161b28', '#1e2534', '#262d3c', '#302b36', '#3e2528'].map(hex);
	for (let y = 0; y < H; y++) {
		const t = Math.pow(y / H, 1.35);
		for (let x = 0; x < W; x++) {
			const haze = (fbm(x / 160, y / 110, 21, 3) - 0.5) * 0.08;
			ditherRamp(buf, x, y, t + haze, sky);
		}
	}
	const farCol = hex('#19202e'), farRim = hex('#252f40'), winCol = hex('#7d462d');
	let x = -10, bi = 0;
	while (x < W + 20) {
		const bw = 36 + Math.floor(hash(bi, 1) * 56);
		const bh = 165 + Math.floor(hash(bi, 2) * 185);
		const y0 = H - bh;
		fillRect(buf, x, y0, bw, bh, farCol);
		fillRect(buf, x, y0, 2, bh, farRim);
		if (hash(bi, 3) > 0.45) {
			const sw = 8 + Math.floor(hash(bi, 4) * 8);
			const sh = 35 + Math.floor(hash(bi, 5) * 52);
			const sx = x + Math.floor(bw * 0.3);
			fillRect(buf, sx, y0 - sh, sw, sh, farCol);
			for (let k = 0; k < 46; k++) {
				const px = sx + (sw >> 1) + k * 0.6 + Math.sin(k * 0.16 + bi) * 5;
				const py = y0 - sh - k * 1.1;
				const r = 4 + k * 0.22;
				for (let dy = -r; dy <= r; dy++) for (let dx = -r; dx <= r; dx++) {
					const d = Math.hypot(dx, dy) / r;
					if (d < 1 && (1 - d) * (1 - k / 52) * 0.45 > bayer((px + dx) | 0, (py + dy) | 0))
						setPx(buf, px + dx, py + dy, hex('#242d3d'));
				}
			}
		} else {
			fillRect(buf, x + 6, y0 - 20, Math.max(8, bw - 12), 20, farCol);
			fillRect(buf, x + (bw >> 1) - 3, y0 - 48, 6, 28, farCol);
		}
		for (let wy = y0 + 16; wy < H - 85; wy += 12) {
			for (let wx = x + 6; wx < x + bw - 6; wx += 8) {
				if (hash(wx * 3, wy * 7) > 0.83) { setPx(buf, wx, wy, winCol); setPx(buf, wx, wy + 1, winCol); }
			}
		}
		x += bw + 12 + Math.floor(hash(bi, 6) * 24);
		bi++;
	}
	const midCol = hex('#121621'), midEdge = hex('#1d2433');
	const span = 220;
	for (let ax = -40; ax < W + span; ax += span) {
		const pw = 34;
		fillRect(buf, ax, 112, pw, H - 112, midCol);
		fillRect(buf, ax, 112, 2, H - 112, midEdge);
		for (let ry = 180; ry < H - 40; ry += 64) fillRect(buf, ax - 3, ry, pw + 6, 5, midEdge);
		fillRect(buf, ax, 112, span, 22, midCol);
		fillRect(buf, ax, 112, span, 2, midEdge);
		const cx = ax + pw + (span - pw) * 0.5;
		const rx = (span - pw) * 0.5;
		for (let px = ax + pw; px < ax + span; px++) {
			const nx = (px - cx) / rx;
			const ay = Math.round(134 + (1 - Math.sqrt(Math.max(0, 1 - nx * nx))) * 46);
			for (let py = 134; py < ay; py++) setPx(buf, px, py, midCol);
		}
		const cabX = ax + pw + 34;
		for (let cy = 134; cy < 225; cy++) setPx(buf, cabX + Math.round(Math.sin(cy * 0.05 + ax) * 2), cy, hex('#1a202e'));
	}
	for (const lx of [225, 765]) {
		fillRect(buf, lx - 8, 128, 16, 12, hex('#1a202d'));
		fillRect(buf, lx - 6, 136, 12, 4, hex('#592519'));
		for (let y = 140; y < H; y++) {
			const wobble = Math.round(Math.sin(y * 0.06 + lx) * 1.1);
			for (let dx = -3; dx <= 3; dx++) {
				const c = Math.abs(dx) <= 1 ? hex('#6c2e1e') : hex('#431b15');
				if (Math.abs(dx) < 3 || hash(lx + dx, y) > 0.42) setPx(buf, lx + dx + wobble, y, c);
			}
		}
		for (let y = H - 70; y < H; y++) for (let dx = -28; dx <= 28; dx++) {
			const d = Math.hypot(dx / 28, (H - y) / 70);
			if (d < 1 && (1 - d) * 0.45 > bayer(lx + dx, y)) setPx(buf, lx + dx, y, hex('#602719'), 110);
		}
	}
	for (let y = H - 105; y < H; y++) {
		const k = Math.pow((y - (H - 105)) / 105, 1.5) * 0.5;
		for (let gx = 0; gx < W; gx++) if (k > bayer(gx, y)) setPx(buf, gx, y, hex('#522016'), 130);
	}
	for (let i = 0; i < 65; i++) {
		setPx(buf, Math.floor(hash(i, 41) * W), Math.floor(hash(i, 42) * H), i % 4 === 0 ? hex('#6e3622') : hex('#2f394a'));
	}
	X.png(path.join(OUT, 'bg_ruins.png'), W, H, buf);
}

// ═══ 3C. 저궤도 · 정박지 (4.결계 위성 · 5.모함) ═══════════════
function genOrbit() {
	const buf = makeBuf();
	const space = ['#060711', '#080b18', '#0c1022', '#10172f'].map(hex);
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) ditherRamp(buf, x, y, y / H, space);
	const neb1 = hex('#24163a'), neb2 = hex('#152645');
	for (let y = 0; y < H - 90; y++) {
		for (let x = 0; x < W; x++) {
			const dist = Math.abs((y - 160) - (x - W * 0.5) * 0.28) / 145;
			const n = fbm(x / 135, y / 95, 33, 4);
			const band = Math.max(0, 1.0 - dist) * n;
			if (band > 0.34 && (band - 0.34) * 1.9 > bayer(x, y)) setPx(buf, x, y, neb1);
			else if (band > 0.22 && (band - 0.22) * 1.4 > bayer(x, y)) setPx(buf, x, y, neb2);
		}
	}
	for (let i = 0; i < 250; i++) {
		const sx = Math.floor(hash(i, 11) * W);
		const sy = Math.floor(hash(i, 12) * (H - 95));
		const br = hash(i, 13);
		const col = br > 0.85 ? hex('#8ca8cf') : (br > 0.5 ? hex('#4e6284') : hex('#2c3852'));
		setPx(buf, sx, sy, col);
		if (br > 0.94) {
			setPx(buf, sx - 1, sy, hex('#374766')); setPx(buf, sx + 1, sy, hex('#374766'));
			setPx(buf, sx, sy - 1, hex('#374766')); setPx(buf, sx, sy + 1, hex('#374766'));
		}
	}
	for (let x = 0; x < W; x++) {
		const nx = (x - W * 0.5) / (W * 0.55);
		const ry = Math.round(140 + nx * nx * 135);
		if (Math.abs(x - 420) < 42 || Math.abs(x - 710) < 28) continue;
		for (let dy = 0; dy < 4; dy++) setPx(buf, x, ry + dy, dy === 0 ? hex('#2a3652') : hex('#161d30'));
	}
	for (const [dx, dy, dw, dh] of [[398, 136, 12, 4], [435, 146, 9, 3], [412, 152, 7, 3], [696, 158, 11, 4], [722, 166, 8, 3]]) {
		fillRect(buf, dx, dy, dw, dh, hex('#1d2740'));
		fillRect(buf, dx, dy, dw, 1, hex('#334466'));
	}
	const pcx = W * 0.5, pcy = H + 980, pr = 1075;
	const atmo = [hex('#162a48'), hex('#224672'), hex('#366898'), hex('#568ab8')];
	const surface = [hex('#0c172b'), hex('#11223d'), hex('#172f52'), hex('#234268')];
	for (let y = H - 155; y < H; y++) {
		for (let x = 0; x < W; x++) {
			const d = Math.hypot(x - pcx, y - pcy) - pr;
			if (d >= 0 && d < 26) {
				const k = 1 - d / 26;
				if (k * k * 0.9 > bayer(x, y)) setPx(buf, x, y, atmo[Math.min(atmo.length - 1, Math.floor(k * atmo.length))]);
			} else if (d < 0) {
				const depth = Math.min(1, -d / 18);
				const cl = fbm(x / 85, y / 18, 61, 3);
				if (depth < 0.35) setPx(buf, x, y, atmo[3]);
				else ditherRamp(buf, x, y, cl * 0.85, surface);
			}
		}
	}
	X.png(path.join(OUT, 'bg_orbit.png'), W, H, buf);
}

// ═══ 3D. 지핵 발전소 샤프트 (6. 지핵 굴착기) ═════════════════
function genReactor() {
	const buf = makeBuf();
	const bg = ['#0d1018', '#121621', '#181d2a', '#211b23', '#2f1b1d'].map(hex);
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) ditherRamp(buf, x, y, Math.pow(y / H, 1.4), bg);
	for (let y = 18; y < H - 50; y += 22) {
		fillRect(buf, 170, y, W - 340, 8, hex('#161b26'));
		fillRect(buf, 170, y + 8, W - 340, 2, hex('#1e2432'));
		if (y > 240 && y < 440) fillRect(buf, 290, y + 11, W - 580, 2, hex('#3a1b18'));
	}
	for (const [px, pw] of [[95, 38], [160, 26], [235, 18], [W - 253, 18], [W - 186, 26], [W - 133, 38]]) {
		fillRect(buf, px, 0, pw, H, hex('#141924'));
		fillRect(buf, px + 3, 0, Math.max(3, pw >> 2), H, hex('#1e2534'));
		fillRect(buf, px + pw - 4, 0, 4, H, hex('#0c0f16'));
		for (let y = 24; y < H; y += 54) {
			fillRect(buf, px - 3, y, pw + 6, 7, hex('#1c2230'));
			fillRect(buf, px - 3, y, pw + 6, 2, hex('#272f40'));
		}
	}
	for (const cy of [155, 340]) {
		fillRect(buf, 80, cy, W - 160, 5, hex('#1b202d'));
		fillRect(buf, 80, cy - 10, W - 160, 2, hex('#161a25'));
		for (let rx = 96; rx < W - 96; rx += 28) {
			fillRect(buf, rx, cy - 10, 2, 10, hex('#161a25'));
			if (rx % 112 === 96) setPx(buf, rx, cy - 11, hex('#874128'));
		}
	}
	for (let y = H - 120; y < H; y++) {
		const k = Math.pow((y - (H - 120)) / 120, 1.5) * 0.58;
		for (let x = 0; x < W; x++) if (k > bayer(x, y)) setPx(buf, x, y, hex('#5c2317'), 145);
	}
	X.png(path.join(OUT, 'bg_reactor.png'), W, H, buf);
}

genStorm();
genRuins();
genOrbit();
genReactor();
console.log('exported 4 pixel backgrounds to art/pixel/');
