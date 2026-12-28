# -*- coding: utf-8 -*-
"""Builds docs/index.html (self-contained) from content.py + screenshots.
usage: build_manual.py <shots_dir> <out.html>"""
import base64, io, os, re, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from content import SECTIONS, VERSION

SHOTS, OUT = sys.argv[1], sys.argv[2]

def img(name, cap):
    p = os.path.join(SHOTS, name + ".png")
    if not os.path.exists(p):
        return f'<figure class="shot missing"><figcaption>{cap}</figcaption></figure>'
    im = Image.open(p).convert("RGB")
    im = im.resize((640, int(640 * im.height / im.width)), Image.LANCZOS)
    b = io.BytesIO(); im.save(b, "JPEG", quality=82)
    data = base64.b64encode(b.getvalue()).decode()
    return (f'<figure class="shot"><img loading="lazy" alt="{cap}" src="data:image/jpeg;base64,{data}">'
            f'<figcaption>{cap}</figcaption></figure>')

SVG = {
"strip": '''<svg class="fig" viewBox="0 0 720 150" role="img" aria-label="Pasek kategorii menu">
<rect x="0" y="0" width="720" height="150" rx="12" fill="#0b1a14"/>
<g font-family="Segoe UI,Arial" font-size="13" fill="#e6fff7">
<rect x="20" y="20" width="56" height="110" rx="8" fill="#14261f" stroke="#1de9b6"/>
<text x="48" y="15" text-anchor="middle" fill="#9fe8d4" font-size="11">pasek</text>
''' + "".join(f'<circle cx="48" cy="{32+i*17}" r="6" fill="{"#1de9b6" if i==2 else "#5d7a70"}"/>' for i in range(6)) + "".join(
    f'<g><rect x="{100+i*102}" y="38" width="92" height="74" rx="10" fill="#14261f" stroke="#2a4a3f"/>'
    f'<text x="{146+i*102}" y="70" text-anchor="middle" font-weight="600">{n}</text>'
    f'<text x="{146+i*102}" y="92" text-anchor="middle" fill="#9fe8d4" font-size="11">{d}</text></g>'
    for i, (n, d) in enumerate([("Własne", "10 ulubionych"), ("Lot", "telemetria"), ("PRO", "nowość 6.0"),
                                ("Model", "wg typu"), ("Podstawowe", "kanały, GV, SF"), ("System", "język, PIN")])) + '''
<path d="M78 77 H96" stroke="#1de9b6" stroke-width="2" marker-end="url(#a)"/>
<defs><marker id="a" markerWidth="8" markerHeight="8" refX="6" refY="4" orient="auto"><path d="M0,0 L8,4 L0,8 z" fill="#1de9b6"/></marker></defs>
</g></svg>''',
"cruise": '''<svg class="fig" viewBox="0 0 420 300" role="img" aria-label="Stany tempomatu">
<defs><marker id="m" markerWidth="9" markerHeight="9" refX="7" refY="4.5" orient="auto"><path d="M0,0 L9,4.5 L0,9 z" fill="#1de9b6"/></marker></defs>
<rect width="420" height="300" rx="12" fill="#0b1a14"/>
<g font-family="Segoe UI,Arial" fill="#e6fff7" font-size="14" text-anchor="middle">
<rect x="10" y="40" width="140" height="70" rx="12" fill="#14261f" stroke="#5d7a70" stroke-width="2"/>
<text x="80" y="70" font-weight="700">ROZŁĄCZONY</text><text x="80" y="92" font-size="12" fill="#9fe8d4">gaz = drążek</text>
<rect x="270" y="40" width="140" height="70" rx="12" fill="#0f3d31" stroke="#1de9b6" stroke-width="2"/>
<text x="340" y="70" font-weight="700">WŁĄCZONY</text><text x="340" y="92" font-size="12" fill="#9fe8d4">gaz = tempomat</text>
<path d="M152 62 H264" stroke="#1de9b6" stroke-width="2.5" marker-end="url(#m)"/>
<text x="210" y="54" font-size="12">SH↓ (chwilowy)</text>
<path d="M268 92 H156" stroke="#ff5c5c" stroke-width="2.5" marker-end="url(#m)"/>
<text x="210" y="132" font-size="12" fill="#ffb3b3">gaz &lt; −15 % / odcięcie</text>
<rect x="40" y="170" width="340" height="100" rx="10" fill="#14261f" stroke="#2a4a3f"/>
<text x="210" y="195" font-size="12" fill="#9fe8d4">EdgeTX (działa także bez skryptów)</text>
<text x="210" y="220" font-size="13">LS a&lt;x: THR &lt; −15  →  reset</text>
<text x="210" y="242" font-size="13">LS STICKY(SH↓, reset)  →  stan</text>
<text x="210" y="264" font-size="13">Mikser DR_CRU: Zastąp, MAX × waga, gdy STICKY</text>
</g></svg>''',
"msw": '''<svg class="fig" viewBox="0 0 640 170" role="img" aria-label="Wyjścia MultiSwitch">
<rect width="640" height="170" rx="12" fill="#0b1a14"/>
<g font-family="Segoe UI,Arial" fill="#e6fff7" font-size="13" text-anchor="middle">
<rect x="20" y="55" width="130" height="60" rx="10" fill="#0f3d31" stroke="#1de9b6"/><text x="85" y="80" font-weight="700">MultiSwitch</text><text x="85" y="100" font-size="11" fill="#9fe8d4">F01..F16</text>
<path d="M150 70 L230 40" stroke="#1de9b6" stroke-width="2"/><path d="M150 100 L230 130" stroke="#1de9b6" stroke-width="2"/>
<rect x="230" y="18" width="180" height="44" rx="8" fill="#14261f" stroke="#2a4a3f"/><text x="320" y="38">Bezpośrednie</text><text x="320" y="54" font-size="11" fill="#9fe8d4">linia MSW na kanale funkcji</text>
<rect x="230" y="108" width="180" height="44" rx="8" fill="#14261f" stroke="#2a4a3f"/><text x="320" y="128">Kodowane</text><text x="320" y="144" font-size="11" fill="#9fe8d4">linia MSWC na CH16</text>
<text x="520" y="38" font-size="12">CH9 ±100 %, CH10 ±100 % …</text>
<text x="520" y="128" font-size="12">−88 % … +100 % (poziom = funkcja)</text>
</g></svg>''',
}

def render(body):
    body = re.sub(r"\{\{img:([\w]+)\|([^}]*)\}\}", lambda m: img(m.group(1), m.group(2)), body)
    body = re.sub(r"\{\{svg:(\w+)\}\}", lambda m: SVG[m.group(1)], body)
    return body

def hero_img():
    t = img("home", "")
    m = re.search(r'src="([^"]+)"', t)
    return f'<div class="device"><div class="screen"><img alt="Ekran główny PL18 Ultra OS" src="{m.group(1)}"></div><span class="lbl">RadioMaster TX16S</span></div>' if m else ""
HERO = hero_img()

toc, secs = [], []
for i, (sid, title, tag, body) in enumerate(SECTIONS, 1):
    t = f' <span class="tag">{tag}</span>' if tag else ""
    toc.append(f'<a href="#{sid}"><span class="n">{i:02d}</span>{title}</a>')
    secs.append(f'<section id="{sid}"><h2><span class="sec-num">{i:02d}</span>{title}{t}</h2>{render(body)}</section>')

CSS = r"""
:root{--bg:#f6faf8;--surface:#fff;--alt:#eef5f2;--border:#cfe0d9;--text:#0d1f19;--muted:#4b6359;--head:#08130f;--accent:#1de9b6;--accent2:#0e7a5e;--soft:#e6fbf4;--warn:#b45309;--warnbg:#fff7e6;--info:#0e5aa8;--infobg:#eaf3ff;--code:#e8f1ed;--shadow:0 2px 10px rgba(0,30,20,.07);--sb:290px;--tb:60px}
[data-theme=dark]{--bg:#07110d;--surface:#0e1a15;--alt:#13231c;--border:#23382f;--text:#e3f5ee;--muted:#93ada3;--accent2:#1de9b6;--soft:#0f2a21;--warnbg:#2b1f08;--warn:#f5b44a;--infobg:#0c1d30;--info:#7cb8ff;--code:#172a22;--shadow:0 4px 16px rgba(0,0,0,.4)}
*{box-sizing:border-box}html{scroll-behavior:smooth;scroll-padding-top:80px}
body{margin:0;font-family:"Segoe UI",system-ui,Roboto,Arial,sans-serif;font-size:15.5px;line-height:1.65;color:var(--text);background:var(--bg)}
.topbar{position:fixed;inset:0 0 auto 0;height:var(--tb);background:var(--head);color:#eafff8;display:flex;align-items:center;gap:14px;padding:0 18px;z-index:20;border-bottom:3px solid var(--accent)}
.logo{font-weight:800;letter-spacing:.5px}.logo b{color:var(--accent)}.ver{font-size:12px;background:#163a2f;color:var(--accent);padding:2px 8px;border-radius:10px}
.topbar .sp{flex:1}.topbar button,.topbar input{font:inherit;font-size:14px;border-radius:8px;border:1px solid #2c4a3f;background:#10241d;color:#eafff8;padding:6px 10px}
.topbar input{width:260px}.topbar button{cursor:pointer}#menuBtn{display:none}
nav{position:fixed;top:var(--tb);bottom:0;left:0;width:var(--sb);overflow:auto;background:var(--surface);border-right:1px solid var(--border);padding:14px 10px}
nav a{display:flex;gap:8px;padding:7px 10px;border-radius:8px;color:var(--text);text-decoration:none;font-size:14px}
nav a:hover,nav a.on{background:var(--soft);color:var(--accent2)}nav .n{font-family:Consolas,monospace;color:var(--muted);font-size:12px;padding-top:2px}
main{margin-left:var(--sb);padding:calc(var(--tb) + 26px) 40px 80px;max-width:calc(var(--sb) + 1040px)}
.hero{background:linear-gradient(135deg,#08130f,#0f3d31);color:#eafff8;border-radius:16px;padding:30px 34px;margin-bottom:30px;box-shadow:var(--shadow)}
.hero h1{margin:0 0 6px;font-size:34px}.hero h1 b{color:var(--accent)}.hero p{margin:6px 0;color:#bfeee0}
.chips span{display:inline-block;margin:10px 6px 0 0;padding:4px 10px;border-radius:12px;background:#163a2f;color:var(--accent);font-size:13px}
section{background:var(--surface);border:1px solid var(--border);border-radius:14px;padding:22px 28px;margin:0 0 24px;box-shadow:var(--shadow)}
h2{margin:0 0 14px;font-size:24px;display:flex;align-items:center;gap:12px;flex-wrap:wrap}h3{margin:22px 0 8px;color:var(--accent2)}h4{margin:0 0 6px}
.sec-num{background:var(--accent);color:#04261c;font-family:Consolas,monospace;font-size:15px;border-radius:8px;padding:2px 9px}
.tag{font-size:12px;background:#ffcd00;color:#2a2000;border-radius:10px;padding:2px 9px;font-weight:700}
table{width:100%;border-collapse:collapse;margin:10px 0 16px;font-size:14.5px}th,td{border:1px solid var(--border);padding:7px 10px;text-align:left;vertical-align:top}th{background:var(--alt)}
code{background:var(--code);padding:1px 6px;border-radius:5px;font-family:Consolas,"DejaVu Sans Mono",monospace;font-size:13.5px}
.callout{border-left:5px solid;border-radius:8px;padding:12px 16px;margin:14px 0}.callout.warn{border-color:var(--warn);background:var(--warnbg)}.callout.info{border-color:var(--info);background:var(--infobg)}.callout.tip{border-color:var(--accent2);background:var(--soft)}
.grid2{display:grid;grid-template-columns:1fr 1fr;gap:16px;align-items:start}.card{background:var(--alt);border:1px solid var(--border);border-radius:12px;padding:14px 16px}.card p{margin:0}
.shots{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:14px;margin:10px 0}
figure.shot{margin:12px 0;background:#000;border-radius:12px;overflow:hidden;border:1px solid var(--border)}figure.shot img{display:block;width:100%;height:auto;cursor:zoom-in}
figcaption{background:var(--alt);color:var(--muted);font-size:13px;padding:6px 10px}
.fig{width:100%;max-width:720px;height:auto;display:block;margin:12px 0}
ol.steps{counter-reset:s;list-style:none;padding:0}ol.steps li{counter-increment:s;position:relative;padding:6px 0 6px 42px}
ol.steps li:before{content:counter(s);position:absolute;left:0;top:5px;width:28px;height:28px;border-radius:50%;background:var(--accent);color:#04261c;font-weight:700;display:flex;align-items:center;justify-content:center}
details{border:1px solid var(--border);border-radius:10px;padding:10px 14px;margin:8px 0;background:var(--alt)}summary{cursor:pointer;font-weight:600}
.filter{width:100%;padding:9px 12px;border-radius:8px;border:1px solid var(--border);background:var(--alt);color:var(--text);font:inherit}
mark{background:#ffe066;color:#000;border-radius:3px}
#lb{position:fixed;inset:0;background:rgba(0,0,0,.85);display:none;align-items:center;justify-content:center;z-index:50;cursor:zoom-out}#lb img{max-width:94vw;max-height:90vh;border-radius:10px}
#searchRes{position:fixed;top:var(--tb);right:18px;width:420px;max-height:60vh;overflow:auto;background:var(--surface);border:1px solid var(--border);border-radius:0 0 12px 12px;box-shadow:var(--shadow);display:none;z-index:30}
#searchRes a{display:block;padding:8px 12px;color:var(--text);text-decoration:none;border-bottom:1px solid var(--border);font-size:14px}#searchRes a:hover{background:var(--soft)}#searchRes small{color:var(--muted)}
footer{color:var(--muted);font-size:13px;text-align:center;margin-top:30px}
.hero{display:grid;grid-template-columns:1.1fr 1fr;gap:26px;align-items:center;background:radial-gradient(120% 140% at 0% 0%,#0f3d31 0%,#08130f 55%,#050c09 100%);position:relative;overflow:hidden}
.hero:after{content:"";position:absolute;right:-60px;top:-60px;width:260px;height:260px;border-radius:50%;background:radial-gradient(#1de9b633,transparent 70%)}
.device{background:linear-gradient(160deg,#2a2f33,#111417);border-radius:22px;padding:16px 16px 26px;box-shadow:0 18px 40px rgba(0,0,0,.55),inset 0 1px 0 #ffffff22;position:relative}
.device .screen{border-radius:8px;overflow:hidden;border:2px solid #000;box-shadow:0 0 0 1px #ffffff14}
.device img{display:block;width:100%}
.device .lbl{position:absolute;bottom:6px;left:0;right:0;text-align:center;font-size:11px;letter-spacing:2px;color:#8fa6a0;text-transform:uppercase}
section{border-top:3px solid var(--accent)}
h2{padding-bottom:10px;border-bottom:1px solid var(--border)}
.card{border-left:3px solid var(--accent);transition:transform .15s}.card:hover{transform:translateY(-2px)}
table{border-radius:10px;overflow:hidden;border-style:hidden;box-shadow:0 0 0 1px var(--border)}
tr:nth-child(even) td{background:var(--alt)}
section > figure.shot{max-width:640px}
figure.shot{box-shadow:var(--shadow);transition:transform .15s}figure.shot:hover{transform:scale(1.015)}
nav a.on{border-left:3px solid var(--accent);padding-left:7px}
@media(max-width:980px){.hero{grid-template-columns:1fr}}
@media(max-width:980px){nav{transform:translateX(-100%);transition:.2s;z-index:25}nav.open{transform:none}main{margin-left:0;padding:calc(var(--tb) + 18px) 14px 60px}#menuBtn{display:block}.topbar input{width:140px}.grid2{grid-template-columns:1fr}#searchRes{width:auto;left:10px;right:10px}}
@media print{.topbar,nav,#searchRes{display:none}main{margin:0;padding:0;max-width:none}section{break-inside:avoid-page;box-shadow:none}.hero{color:#000;background:none;border:2px solid #000}.hero p,.chips span{color:#000}body{background:#fff}details{display:block}details>*{display:block}}
"""

JS = r"""
const $=s=>document.querySelector(s),$$=s=>[...document.querySelectorAll(s)];
const root=document.documentElement;
try{const t=localStorage.getItem('pl18theme');if(t)root.dataset.theme=t}catch(e){}
$('#themeBtn').onclick=()=>{root.dataset.theme=root.dataset.theme==='dark'?'light':'dark';try{localStorage.setItem('pl18theme',root.dataset.theme)}catch(e){}};
$('#printBtn').onclick=()=>{$$('details').forEach(d=>d.open=true);window.print()};
$('#menuBtn').onclick=()=>$('nav').classList.toggle('open');
$$('nav a').forEach(a=>a.onclick=()=>$('nav').classList.remove('open'));
const secs=$$('section'),links=$$('nav a');
const io=new IntersectionObserver(es=>{es.forEach(e=>{if(e.isIntersecting){links.forEach(l=>l.classList.toggle('on',l.getAttribute('href')==='#'+e.target.id))}})},{rootMargin:'-30% 0px -60% 0px'});
secs.forEach(s=>io.observe(s));
const q=$('#search'),res=$('#searchRes');
document.addEventListener('keydown',e=>{if((e.ctrlKey||e.metaKey)&&e.key.toLowerCase()==='k'){e.preventDefault();q.focus();q.select()}if(e.key==='Escape'){res.style.display='none';$('#lb').style.display='none'}});
const norm=s=>s.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/ł/g,'l');
q.oninput=()=>{const v=norm(q.value.trim());res.innerHTML='';if(v.length<2){res.style.display='none';return}
 let n=0;secs.forEach(s=>{const h=s.querySelector('h2').innerText;s.querySelectorAll('p,li,td,summary,h3').forEach(el=>{if(n>=30)return;const t=el.innerText;const i=norm(t).indexOf(v);if(i<0)return;n++;
 const a=document.createElement('a');a.href='#'+s.id;const pre=t.slice(Math.max(0,i-40),i),hit=t.slice(i,i+v.length),post=t.slice(i+v.length,i+v.length+60);
 a.innerHTML='<small>'+h+'</small><br>…'+pre.replace(/</g,'&lt;')+'<mark>'+hit.replace(/</g,'&lt;')+'</mark>'+post.replace(/</g,'&lt;')+'…';
 a.onclick=()=>{res.style.display='none';setTimeout(()=>{el.scrollIntoView({block:'center'});el.style.outline='2px solid #1de9b6';setTimeout(()=>el.style.outline='',1800)},50)};res.appendChild(a)})});
 if(!n)res.innerHTML='<a>Brak wyników</a>';res.style.display='block'};
const f=$('#sc-filter');if(f)f.oninput=()=>{const v=norm(f.value);$$('#sc-table tbody tr').forEach(r=>r.style.display=norm(r.innerText).includes(v)?'':'none')};
$$('figure.shot img').forEach(i=>i.onclick=()=>{$('#lb img').src=i.src;$('#lb').style.display='flex'});$('#lb').onclick=()=>$('#lb').style.display='none';
"""

html = f"""<!DOCTYPE html>
<html lang="pl" data-theme="light"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>PL18 Ultra OS v{VERSION} — Instrukcja obsługi (RadioMaster TX16S / EdgeTX)</title>
<meta name="description" content="Instrukcja obsługi PL18 Ultra OS v{VERSION} — dotykowy system dla RadioMaster TX16S z EdgeTX.">
<style>{CSS}</style></head><body>
<div class="topbar"><button id="menuBtn" aria-label="Spis treści">☰</button><span class="logo">PL18 <b>Ultra OS</b></span><span class="ver">v{VERSION}</span><span class="sp"></span>
<input id="search" type="search" placeholder="Szukaj… (Ctrl+K)" aria-label="Szukaj"><button id="themeBtn" title="Tryb ciemny / jasny">☾ Motyw</button><button id="printBtn" title="Drukuj / PDF">⎙ PDF</button></div>
<div id="searchRes"></div>
<nav>{''.join(toc)}</nav>
<main>
<div class="hero"><div class="hero-txt"><h1>PL18 <b>Ultra OS</b> v{VERSION}</h1><p>Instrukcja obsługi — RadioMaster TX16S MK2 / MK3, EdgeTX 2.10–2.12</p>
<p>Dotykowy system w stylu FlySky PL18 Paladin Ultra, z funkcjami PRO dla łodzi, makiet i zawodów NS/NSS.</p>
<div class="chips"><span>7 typów modeli</span><span>MultiSwitch 16</span><span>Tempomat</span><span>Telemetria i raport lotu</span><span>PL · DE · EN</span><span>polski głos</span></div></div>{HERO}</div>
{''.join(secs)}
<footer>PL18 Ultra OS v{VERSION} · projekt nieoficjalny · głos: Piper pl-mls_6892-low (CC BY 4.0)</footer>
</main><div id="lb"><img alt=""></div>
<script>{JS}</script></body></html>"""
os.makedirs(os.path.dirname(os.path.abspath(OUT)), exist_ok=True)
open(OUT, "w", encoding="utf-8").write(html)
print(OUT, round(len(html) / 1024), "kB")
