// 3D RadioMaster TX16S MKII for the PL18 preview (three.js, rendered on the viewer's GPU).
// Layout follows the TX16S MKII Quick Start Guide; units are pixels of that drawing
// (world X = x - 512, Y = 340 - y, Z = towards the viewer; front face at Z = FZ).
import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';

const API = await new Promise(res => { if (window.PL18) res(window.PL18); else window.addEventListener('pl18ready', () => res(window.PL18), { once: true }); });
const host = document.getElementById('radio'), cvs = document.getElementById('gl');
const renderer = new THREE.WebGLRenderer({ canvas: cvs, antialias: true, alpha: true });
renderer.setPixelRatio(Math.min(2, window.devicePixelRatio || 1));
renderer.outputColorSpace = THREE.SRGBColorSpace;
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05;
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
const scene = new THREE.Scene();
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(renderer), 0.04).texture;
const camera = new THREE.PerspectiveCamera(28, 1, 10, 6000);
const radio = new THREE.Group(); scene.add(radio);
const P = (x, y) => [x - 512, 340 - y];
const FZ = 34;

// ---------- materials
const plastic = new THREE.MeshPhysicalMaterial({ color: 0x17191c, roughness: 0.58, metalness: 0.05, clearcoat: 0.15, clearcoatRoughness: 0.6 });
const plasticDark = new THREE.MeshPhysicalMaterial({ color: 0x15181a, roughness: 0.7, metalness: 0.05 });
const rubber = new THREE.MeshStandardMaterial({ color: 0x1b1e21, roughness: 0.95 });
const chrome = new THREE.MeshStandardMaterial({ color: 0xe8edf0, roughness: 0.18, metalness: 1.0 });
const alu = new THREE.MeshStandardMaterial({ color: 0x8f989e, roughness: 0.35, metalness: 1.0 });
const gunmetal = new THREE.MeshStandardMaterial({ color: 0x3a4045, roughness: 0.4, metalness: 0.9 });
const glossBlack = new THREE.MeshPhysicalMaterial({ color: 0x050607, roughness: 0.15, metalness: 0.0, clearcoat: 1, clearcoatRoughness: 0.05 });
function canvasTex(w, h, draw, rep) { const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; if (rep) { t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(rep[0], rep[1]); } return t; }
const knurl = canvasTex(256, 32, (g, w, h) => { for (let i = 0; i < w; i += 4) { g.fillStyle = (i / 4) % 2 ? '#3a4146' : '#9aa4aa'; g.fillRect(i, 0, 4, h); } });
const knurlMat = new THREE.MeshStandardMaterial({ map: knurl, roughness: 0.35, metalness: 0.9 });
const grip = canvasTex(128, 128, (g, w, h) => { g.fillStyle = '#1a1d20'; g.fillRect(0, 0, w, h); g.fillStyle = '#2a2f33'; for (let y = 0; y < h; y += 8) for (let x = (y / 8) % 2 * 4; x < w; x += 8) { g.beginPath(); g.arc(x, y, 2, 0, 7); g.fill(); } }, [6, 6]);
function label(text, w, h, opts = {}) {
  const sc = 8, t = canvasTex(w * sc, h * sc, (g, W, H) => { g.fillStyle = opts.bg || 'rgba(0,0,0,0)'; g.fillRect(0, 0, W, H); g.fillStyle = opts.color || '#d6dfdb';
    g.font = `${opts.style || ''} ${opts.weight || 700} ${Math.round(H * (opts.size || 0.62))}px Rob, Arial`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, W / 2, H / 2 + H * 0.04); });
  return new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ map: t, transparent: true, toneMapped: false, depthWrite: false }));
}
const pickables = [];
function pick(m, data) { m.userData = data; pickables.push(m); return m; }
function add(m, x, y, z, parent = radio) { const [X, Y] = P(x, y); m.position.set(X, Y, z); m.castShadow = true; m.receiveShadow = true; parent.add(m); return m; }

// ---------- body
const sh = new THREE.Shape();
const mv = (x, y) => sh.moveTo(...P(x, y)), ln = (x, y) => sh.lineTo(...P(x, y)), qd = (cx, cy, x, y) => sh.quadraticCurveTo(...P(cx, cy), ...P(x, y));
mv(340, 186); qd(332, 186, 328, 194); ln(318, 214); qd(316, 220, 316, 230); ln(316, 480); qd(316, 506, 342, 506); ln(680, 506); qd(706, 506, 706, 480);
ln(706, 230); qd(706, 220, 704, 214); ln(694, 194); qd(690, 186, 682, 186); ln(600, 186); qd(596, 186, 594, 180); ln(590, 158); qd(588, 150, 580, 150);
ln(450, 150); qd(442, 150, 440, 158); ln(436, 180); qd(434, 186, 430, 186); ln(340, 186);
const bodyGeo = new THREE.ExtrudeGeometry(sh, { depth: 22, bevelEnabled: true, bevelThickness: 6, bevelSize: 6, bevelSegments: 6, curveSegments: 24 });
bodyGeo.translate(0, 0, FZ - 28);
const body = new THREE.Mesh(bodyGeo, plastic); body.castShadow = true; body.receiveShadow = true; radio.add(body);
// rubber grips on the lower sides
for (const s of [-1, 1]) { const g = new THREE.Mesh(new RoundedBoxGeometry(20, 210, 30, 4, 6), new THREE.MeshStandardMaterial({ map: grip, color: 0xffffff, roughness: 0.95 }));
  add(g, s < 0 ? 322 : 700, 392, FZ - 18); }
// face panels / recesses
add(new THREE.Mesh(new RoundedBoxGeometry(236, 136, 4, 4, 3), plasticDark), 510, 440, FZ);
add(new THREE.Mesh(new RoundedBoxGeometry(56, 106, 3, 4, 3), plasticDark), 368, 447, FZ);

// ---------- gimbals
const stickGroups = {};
for (const [id, x, y] of [['L', 398, 282], ['R', 612, 282]]) {
  const well = new THREE.Mesh(new THREE.CylinderGeometry(54, 54, 2, 96), new THREE.MeshStandardMaterial({ color: 0x111315, roughness: 0.85 })); well.rotation.x = Math.PI / 2; add(well, x, y, FZ + 0.2);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(54, 2.2, 16, 96), gunmetal); add(ring, x, y, FZ + 1);
  for (let i = 0; i < 4; i++) { const sc = new THREE.Mesh(new THREE.CylinderGeometry(2.2, 2.2, 1.5, 16), chrome); sc.rotation.x = Math.PI / 2; const a = Math.PI / 4 + i * Math.PI / 2; add(sc, x + Math.cos(a) * 44, y + Math.sin(a) * 44, FZ + 1.5); }
  const plate = new THREE.Mesh(new RoundedBoxGeometry(70, 46, 4, 3, 2), new THREE.MeshStandardMaterial({ color: 0x23272a, roughness: 0.5, metalness: 0.6 })); add(plate, x, y, FZ + 2);
  const boot = new THREE.Mesh(new THREE.SphereGeometry(13, 32, 16, 0, Math.PI * 2, 0, Math.PI / 2), rubber); boot.rotation.x = Math.PI / 2; add(boot, x, y, FZ + 3);
  const piv = new THREE.Group(); add(piv, x, y, FZ + 4);
  const shaft = new THREE.Mesh(new THREE.CylinderGeometry(2.6, 3.2, 34, 24), chrome); shaft.rotation.x = Math.PI / 2; shaft.position.z = 17; shaft.castShadow = true; piv.add(shaft);
  const cap = new THREE.Mesh(new THREE.CylinderGeometry(8.5, 8.5, 13, 48), [knurlMat, alu, alu]); cap.rotation.x = Math.PI / 2; cap.position.z = 38; cap.castShadow = true; piv.add(cap);
  pick(cap, { t: 'stick', s: id }); pick(shaft, { t: 'stick', s: id });
  stickGroups[id] = piv;
}
// ---------- screen
const lcdTex = new THREE.CanvasTexture(API.lcd); lcdTex.colorSpace = THREE.SRGBColorSpace; lcdTex.anisotropy = 8; lcdTex.minFilter = THREE.LinearFilter;
add(new THREE.Mesh(new RoundedBoxGeometry(226, 128, 3, 4, 2), glossBlack), 509, 441, FZ + 2.4);
const screen = new THREE.Mesh(new THREE.PlaneGeometry(216, 122.4), new THREE.MeshBasicMaterial({ map: lcdTex, toneMapped: false })); add(screen, 509, 441, FZ + 4.0); screen.castShadow = false;
pick(screen, { t: 'scr' });
const glass = new THREE.Mesh(new THREE.PlaneGeometry(224, 126), new THREE.MeshPhysicalMaterial({ color: 0xffffff, roughness: 0.04, metalness: 0, transparent: true, opacity: 0.08, clearcoat: 1 })); add(glass, 509, 441, FZ + 4.2); glass.castShadow = false;
API.onFrame = () => { lcdTex.needsUpdate = true; };

// ---------- keys
const keyMeshes = {};
function keyBtn(text, k, x, y, w, h) {
  const m = new THREE.Mesh(new RoundedBoxGeometry(w, h, 5, 3, 1.6), plastic.clone()); m.material.color.set(0x30363a); add(m, x, y, FZ + 3);
  const l = label(text, w * 0.9, h * 0.8, { size: 0.58 }); l.position.z = 2.6; m.add(l);
  pick(m, { t: 'key', k }); keyMeshes[k] = m; return m;
}
keyBtn('SYS', 'sys', 372, 378, 44, 15); keyBtn('MDL', 'mdl', 650, 378, 44, 15);
[['RTN', 'rtn', 409], ['PAGE>', 'pgr', 433], ['PAGE<', 'pgl', 457], ['TELE', 'tele', 481]].forEach(([t, k, y]) => keyBtn(t, k, 368, y, 34, 15));
// menu wheel (roller)
const rollTex = canvasTex(64, 512, (g, w, h) => { for (let i = 0; i < h; i += 8) { g.fillStyle = (i / 8) % 2 ? '#2b3034' : '#6c757b'; g.fillRect(0, i, w, 8); } });
rollTex.wrapS = rollTex.wrapT = THREE.RepeatWrapping;
add(new THREE.Mesh(new RoundedBoxGeometry(34, 82, 4, 3, 3), plasticDark), 643, 441, FZ);
const roller = new THREE.Mesh(new THREE.CylinderGeometry(14, 14, 26, 64), [new THREE.MeshStandardMaterial({ map: rollTex, roughness: 0.5, metalness: 0.7 }), gunmetal, gunmetal]);
roller.rotation.z = Math.PI / 2; add(roller, 643, 441, FZ - 4); pick(roller, { t: 'roll' });
// power, logo, lanyard
add(new THREE.Mesh(new RoundedBoxGeometry(64, 20, 4, 3, 2), plasticDark), 510, 286, FZ + 1);
const pwr = new THREE.Mesh(new THREE.CylinderGeometry(7, 7, 4, 40), gunmetal); pwr.rotation.x = Math.PI / 2; add(pwr, 510, 286, FZ + 3.6); pick(pwr, { t: 'pwr' });
const pIcon = label('⏻', 10, 10, { color: '#1de9b6', size: 0.9, weight: 400 }); pIcon.position.set(...P(510, 286), FZ + 5.7); radio.add(pIcon);
const pLab = label('POWER', 30, 6, { color: '#8a9893', size: 0.75 }); pLab.position.set(...P(510, 304), FZ + 0.6); radio.add(pLab);
const logoPlate = new THREE.Mesh(new RoundedBoxGeometry(62, 26, 3, 3, 2), new THREE.MeshStandardMaterial({ map: canvasTex(64, 64, (g, w, h) => { g.fillStyle = '#16191b'; g.fillRect(0, 0, w, h); g.fillStyle = '#2f3438'; for (let y = 2; y < h; y += 4) for (let x = 2 + (y % 8 ? 2 : 0); x < w; x += 4) { g.beginPath(); g.arc(x, y, 1.1, 0, 7); g.fill(); } }, [3, 1.3]), roughness: 0.8 }));
add(logoPlate, 510, 248, FZ + 1.5);
const logo = label('TX16S', 54, 20, { color: '#d3dcd8', style: 'italic', weight: 900, size: 0.8 }); logo.position.set(...P(510, 248), FZ + 3.2); radio.add(logo);
const brand = label('RADIOMASTER', 90, 8, { color: '#5f6d68', size: 0.8 }); brand.position.set(...P(512, 500), FZ + 0.6); radio.add(brand);
const loop = new THREE.Mesh(new RoundedBoxGeometry(40, 40, 5, 3, 6), plasticDark); add(loop, 510, 338, FZ + 1);
const hole = new THREE.Mesh(new THREE.TorusGeometry(8, 2.6, 16, 48), gunmetal); add(hole, 510, 338, FZ + 3.5);
const led = new THREE.Mesh(new THREE.SphereGeometry(1.8, 16, 8), new THREE.MeshBasicMaterial({ color: 0x1de9b6, toneMapped: false })); add(led, 436, 320, FZ + 1);

// ---------- top: handle, antenna, dials, 6POS
const hp = new THREE.CatmullRomCurve3([[398, 196], [398, 150], [404, 130], [420, 124], [610, 124], [626, 130], [632, 150], [632, 196]].map(([x, y]) => new THREE.Vector3(...P(x, y), 14)), false, 'catmullrom', 0.1);
const handle = new THREE.Mesh(new THREE.TubeGeometry(hp, 120, 7, 20, false), plastic); handle.castShadow = true; radio.add(handle);
const ant = new THREE.Mesh(new THREE.CylinderGeometry(3, 4.6, 62, 24), rubber); add(ant, 515, 92, 14);
add(new THREE.Mesh(new RoundedBoxGeometry(18, 22, 18, 3, 3), plasticDark), 515, 132, 14);
const pots = {}, potMesh = {};
for (const [n, x, y] of [['S1', 466, 178], ['S2', 549, 178]]) {
  const base = new THREE.Mesh(new THREE.CylinderGeometry(17, 17, 2, 48), gunmetal); base.rotation.x = Math.PI / 2; add(base, x, y, FZ + 0.5);
  const g = new THREE.Group(); add(g, x, y, FZ + 6);
  const d = new THREE.Mesh(new THREE.CylinderGeometry(14, 14.5, 11, 64), [knurlMat, alu, alu]); d.rotation.x = Math.PI / 2; d.castShadow = true; g.add(d);
  const mark = new THREE.Mesh(new THREE.BoxGeometry(2, 9, 0.6), new THREE.MeshBasicMaterial({ color: 0xffffff })); mark.position.set(0, 6, 5.7); g.add(mark);
  pick(d, { t: 'pot', n }); pots[n] = 0; potMesh[n] = g;
}
const six = []; let sixSel = 2;
for (let i = 0; i < 6; i++) { const x = i < 3 ? 456 + i * 19 : 526 + (i - 3) * 19;
  const b = new THREE.Mesh(new RoundedBoxGeometry(14, 7, 4, 2, 1.5), new THREE.MeshStandardMaterial({ color: 0x30363a, roughness: 0.5, emissive: 0x000000 })); add(b, x, 216, FZ + 2);
  pick(b, { t: 'six', i }); six.push(b); }
function showSix() { six.forEach((b, j) => { b.material.emissive.set(j === sixSel ? 0x1de9b6 : 0x000000); b.material.emissiveIntensity = j === sixSel ? 1.4 : 0; b.material.color.set(j === sixSel ? 0x1de9b6 : 0x30363a); }); }
showSix();

// ---------- switches: front (SA SB SC SD) on the face, shoulders (SE SF SG SH) on the top edge
const SWL = [['SF', 334, 186, 2, 1], ['SE', 354, 186, 3, 1], ['SB', 402, 198, 3, 0], ['SA', 372, 206, 3, 0], ['SH', 688, 186, 2, 1], ['SG', 668, 186, 3, 1], ['SC', 612, 198, 3, 0], ['SD', 644, 206, 3, 0]];
const swIdx = { SA: 1, SB: 2, SC: 3, SD: 4, SE: 5, SF: 6, SG: 7, SH: 8 };
const swPos = { SA: 0, SB: 1, SC: 2, SD: 0, SE: 1, SF: 2, SG: 0, SH: 0 };
const swLever = {};
for (const [n, x, y, np, top] of SWL) {
  const g = new THREE.Group(); add(g, x, y, top ? 14 : FZ + 1);
  if (top) g.rotation.x = -Math.PI / 2;            // lever axis points up (+Y) for shoulder switches
  const nut = new THREE.Mesh(new THREE.CylinderGeometry(6.5, 6.5, 4, 6), chrome); nut.rotation.x = Math.PI / 2; nut.position.z = 2; g.add(nut);
  const piv = new THREE.Group(); piv.position.z = 4; g.add(piv);
  const lev = new THREE.Mesh(new THREE.CylinderGeometry(2.4, 3.2, 22, 20), chrome); lev.rotation.x = Math.PI / 2; lev.position.z = 11; lev.castShadow = true; piv.add(lev);
  const tip = new THREE.Mesh(new THREE.SphereGeometry(2.6, 16, 12), chrome); tip.position.z = 22; piv.add(tip);
  pick(lev, { t: 'sw', n, np }); pick(nut, { t: 'sw', n, np }); pick(tip, { t: 'sw', n, np });
  const lab = label(n, 12, 6, { color: '#a7b8b2', size: 0.85 });
  if (top) { lab.position.set(...P(x, y + 9), FZ + 0.6); radio.add(lab); } else { lab.position.set(...P(x, y + 12), FZ + 0.6); radio.add(lab); }
  swLever[n] = { piv, np };
}
function showSw(n) { const { piv, np } = swLever[n]; const p = swPos[n]; const t = np === 2 ? (p ? 1 : -1) : p - 1; piv.rotation.x = -t * 0.45; }
Object.keys(swPos).forEach(n => { showSw(n); API.sw(swIdx[n], swPos[n]); });

// ---------- side sliders LS / RS, trims T1-T6
const sl = { LS: 0, RS: 0 }, slMesh = {};
for (const [n, x, s] of [['LS', 316, -1], ['RS', 708, 1]]) {
  const slot = new THREE.Mesh(new RoundedBoxGeometry(4, 46, 8, 2, 1.5), plasticDark); add(slot, x + s * 1, 232, 12);
  const k = new THREE.Mesh(new RoundedBoxGeometry(7, 9, 10, 2, 2), alu); add(k, x + s * 3, 232, 12); pick(k, { t: 'slide', n }); slMesh[n] = k;
}
const trims = [0, 0, 0, 0, 0, 0];
for (const [x, y, o, ti] of [[420, 352, 'h', 3], [468, 322, 'v', 1], [598, 352, 'h', 0], [552, 322, 'v', 2], [468, 255, 'v', 4], [552, 255, 'v', 5]]) {
  const m = new THREE.Mesh(new RoundedBoxGeometry(o === 'h' ? 30 : 8, o === 'h' ? 8 : 26, 4, 2, 2), plastic.clone()); m.material.color.set(0x30363a);
  add(m, x, y, FZ + 2); pick(m, { t: 'trim', ti, o });
  for (const d of [-1, 1]) { const r = new THREE.Mesh(new THREE.BoxGeometry(o === 'h' ? 1 : 5, o === 'h' ? 5 : 1, 0.4), new THREE.MeshBasicMaterial({ color: 0x5a646a })); r.position.set(o === 'h' ? d * 9 : 0, o === 'h' ? 0 : d * 8, 2.2); m.add(r); }
}

// ---------- lights
scene.add(new THREE.HemisphereLight(0xbfd8ff, 0x1a1410, 0.35));
const key = new THREE.DirectionalLight(0xffffff, 2.2); key.position.set(-380, 520, 700); key.castShadow = true;
key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -320, right: 320, top: 320, bottom: -320, near: 100, far: 2000 }); key.shadow.bias = -0.0006; key.shadow.radius = 4;
scene.add(key);
const rim = new THREE.DirectionalLight(0x9fe8d4, 0.6); rim.position.set(500, 200, -300); scene.add(rim);

// ---------- state -> PL18
const stk = { L: { x: 0, y: 1024 }, R: { x: 0, y: 0 } };
function sendSticks() {
  API.sticks(stk.L.x, -stk.R.y, -stk.L.y, stk.R.x, pots.S1, pots.S2);
  API.extra(sl.LS, sl.RS, sixSel * 2048 / 5 - 1024, ...trims);
  for (const s of ['L', 'R']) { stickGroups[s].rotation.y = stk[s].x / 1024 * 0.42; stickGroups[s].rotation.x = stk[s].y / 1024 * 0.42; }
  for (const n of ['S1', 'S2']) potMesh[n].rotation.z = -pots[n] / 1024 * 2.4;
  for (const n of ['LS', 'RS']) slMesh[n].position.y = 340 - 232 + sl[n] / 1024 * 17;
}
sendSticks();

// ---------- camera / view
let yaw = -0.12, pitch = 0.1, dist = 1, panX = 0, panY = 0, W = 1, H = 1, camD = 900;
function resize() { W = host.clientWidth; H = host.clientHeight; renderer.setSize(W, H, false); camera.aspect = W / H; camera.updateProjectionMatrix(); }
new ResizeObserver(resize).observe(host); resize();
function placeCamera() {
  const fitH = 500, fitW = 430;
  const vf = THREE.MathUtils.degToRad(camera.fov) / 2;
  const d = Math.max(fitH / 2 / Math.tan(vf), fitW / 2 / (Math.tan(vf) * camera.aspect)) * 1.05 * dist;
  camD = d;
  camera.position.set(panX, 40 + panY, d); camera.lookAt(panX, 46 + panY, 0);
  radio.rotation.set(pitch, yaw, 0);
}

// ---------- interaction
const ray = new THREE.Raycaster(), ndc = new THREE.Vector2();
function cast(ev, objs) { const r = cvs.getBoundingClientRect(); ndc.set((ev.clientX - r.left) / r.width * 2 - 1, -((ev.clientY - r.top) / r.height) * 2 + 1); ray.setFromCamera(ndc, camera); return ray.intersectObjects(objs || pickables, false); }
function lcdXY(hit) { return [Math.max(0, Math.min(479, Math.round(hit.uv.x * 480))), Math.max(0, Math.min(271, Math.round((1 - hit.uv.y) * 272)))]; }
function press(m) { const z0 = m.position.z; m.position.z = z0 - 1.6; setTimeout(() => m.position.z = z0, 130); }
let drag = null, rollAcc = 0;
const facePlane = new THREE.Plane(), tmpV = new THREE.Vector3();
cvs.addEventListener('pointerdown', ev => {
  API.audio(); cvs.setPointerCapture(ev.pointerId);
  if (ev.button === 1 || (ev.button === 0 && ev.shiftKey) || ev.button === 2) { ev.preventDefault(); drag = { t: 'pan', x: ev.clientX, y: ev.clientY, px: panX, py: panY }; cvs.style.cursor = 'move'; return; }
  const hit = cast(ev)[0];
  if (!hit) { drag = { t: 'orbit', x: ev.clientX, y: ev.clientY, yaw, pitch }; cvs.style.cursor = 'grabbing'; return; }
  const d = hit.object.userData;
  if (d.t === 'scr') { const [x, y] = lcdXY(hit); API.tDown(x, y); drag = { t: 'scr' }; }
  else if (d.t === 'key') { press(hit.object); API.key(d.k); }
  else if (d.t === 'pwr') { press(hit.object); API.toast('Zasilanie – w podglądzie zawsze włączone'); }
  else if (d.t === 'six') { sixSel = d.i; showSix(); press(hit.object); sendSticks(); API.beep(1400, 20); }
  else if (d.t === 'trim') { const lp = hit.object.worldToLocal(hit.point.clone()); const dir = d.o === 'h' ? (lp.x > 0 ? 1 : -1) : (lp.y > 0 ? 1 : -1);
    trims[d.ti] = Math.max(-1000, Math.min(1000, trims[d.ti] + dir * 16)); API.beep(trims[d.ti] === 0 ? 1600 : 900, 25); sendSticks(); }
  else if (d.t === 'sw') { const n = d.n; if (n === 'SH') swPos[n] = 2; else swPos[n] = d.np === 2 ? (swPos[n] ? 0 : 2) : (swPos[n] + 1) % 3; showSw(n); API.sw(swIdx[n], swPos[n]); API.beep(700, 12); drag = { t: 'sw', n }; }
  else if (d.t === 'roll') { drag = { t: 'roll', y: ev.clientY, moved: false, long: false }; drag.timer = setTimeout(() => { if (drag && !drag.moved) { drag.long = true; API.key('long'); } }, 700); }
  else if (d.t === 'pot') { drag = { t: 'pot', n: d.n, y: ev.clientY, v: pots[d.n] }; }
  else if (d.t === 'slide') { drag = { t: 'slide', n: d.n, y: ev.clientY, v: sl[d.n] }; }
  else if (d.t === 'stick') { const g = stickGroups[d.s]; const n = new THREE.Vector3(0, 0, 1).applyQuaternion(radio.quaternion); g.getWorldPosition(tmpV);
    facePlane.setFromNormalAndCoplanarPoint(n, tmpV.clone().addScaledVector(n, 38)); drag = { t: 'stick', s: d.s, c: tmpV.clone() }; }
});
cvs.addEventListener('pointermove', ev => {
  if (!drag) { const h = cast(ev)[0]; cvs.style.cursor = h ? (h.object.userData.t === 'scr' ? 'pointer' : (['pot', 'slide', 'roll'].includes(h.object.userData.t) ? 'ns-resize' : 'pointer')) : 'grab'; return; }
  if (drag.t === 'pan') { const k = 2 * camD * Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2) / H;
    panX = Math.max(-260, Math.min(260, drag.px - (ev.clientX - drag.x) * k)); panY = Math.max(-300, Math.min(260, drag.py + (ev.clientY - drag.y) * k)); return; }
  if (drag.t === 'orbit') { yaw = Math.max(-0.75, Math.min(0.75, drag.yaw + (ev.clientX - drag.x) * 0.006)); pitch = Math.max(-0.5, Math.min(0.55, drag.pitch + (ev.clientY - drag.y) * 0.005)); }
  else if (drag.t === 'scr') { const h = cast(ev, [screen])[0]; if (h) { const [x, y] = lcdXY(h); API.tMove(x, y); drag.last = [x, y]; } }
  else if (drag.t === 'roll') { const dy = ev.clientY - drag.y; if (Math.abs(dy) >= 12) { drag.moved = true; clearTimeout(drag.timer); API.key(dy > 0 ? 'next' : 'prev'); roller.rotation.x += dy > 0 ? 0.25 : -0.25; drag.y = ev.clientY; } }
  else if (drag.t === 'pot') { pots[drag.n] = Math.max(-1024, Math.min(1024, drag.v + (drag.y - ev.clientY) * 12)); sendSticks(); }
  else if (drag.t === 'slide') { sl[drag.n] = Math.max(-1024, Math.min(1024, drag.v - (ev.clientY - drag.y) * 18)); sendSticks(); }
  else if (drag.t === 'stick') { const r = cvs.getBoundingClientRect(); ndc.set((ev.clientX - r.left) / r.width * 2 - 1, -((ev.clientY - r.top) / r.height) * 2 + 1); ray.setFromCamera(ndc, camera);
    const p = ray.ray.intersectPlane(facePlane, new THREE.Vector3()); if (p) { const lp = radio.worldToLocal(p.clone()), lc = radio.worldToLocal(drag.c.clone());
      stk[drag.s].x = Math.max(-1, Math.min(1, (lp.x - lc.x) / 15)) * 1024; stk[drag.s].y = Math.max(-1, Math.min(1, -(lp.y - lc.y) / 15)) * 1024; sendSticks(); } }
});
function endDrag(ev) {
  if (!drag) return;
  if (drag.t === 'scr') { const h = cast(ev, [screen])[0]; const [x, y] = h ? lcdXY(h) : (drag.last || [0, 0]); API.tUp(x, y); }
  else if (drag.t === 'roll') { clearTimeout(drag.timer); if (!drag.moved && !drag.long) API.key('enter'); }
  else if (drag.t === 'sw' && drag.n === 'SH') { swPos.SH = 0; showSw('SH'); API.sw(swIdx.SH, 0); }
  else if (drag.t === 'stick') { if (drag.s === 'R') { stk.R.x = 0; stk.R.y = 0; } else stk.L.x = 0; sendSticks(); }
  drag = null; cvs.style.cursor = 'grab';
}
cvs.addEventListener('pointerup', endDrag); cvs.addEventListener('pointercancel', endDrag);
cvs.addEventListener('wheel', ev => { ev.preventDefault(); const h = cast(ev)[0];
  if (h && h.object.userData.t === 'roll') { rollAcc += ev.deltaY; while (Math.abs(rollAcc) >= 40) { const d = rollAcc > 0 ? 1 : -1; API.key(d > 0 ? 'next' : 'prev'); roller.rotation.x += d * 0.25; rollAcc -= d * 40; } return; }
  const r = cvs.getBoundingClientRect(), k = 2 * camD * Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2) / H;
  const nd = Math.max(0.18, Math.min(1.5, dist * (1 + ev.deltaY * 0.0012))), f = 1 - nd / dist;
  panX = Math.max(-260, Math.min(260, panX + (ev.clientX - r.left - W / 2) * k * f)); panY = Math.max(-300, Math.min(260, panY - (ev.clientY - r.top - H / 2) * k * f));
  dist = nd; }, { passive: false });
cvs.addEventListener('mousedown', ev => { if (ev.button === 1) ev.preventDefault(); });
cvs.addEventListener('contextmenu', ev => ev.preventDefault());
// view presets: whole radio / close-up of the screen
function view(v) { yaw = 0; pitch = 0; if (v === 'screen') { dist = 0.42; panX = -3; panY = -147; } else { yaw = -0.12; pitch = 0.1; dist = 1; panX = 0; panY = 0; } }
document.getElementById('vScreen')?.addEventListener('click', () => view('screen'));
document.getElementById('vAll')?.addEventListener('click', () => view('all'));
cvs.addEventListener('dblclick', ev => { if (!cast(ev)[0]) view('all'); });

document.getElementById('load').remove();
renderer.setAnimationLoop(() => { placeCamera(); renderer.render(scene, camera); });
