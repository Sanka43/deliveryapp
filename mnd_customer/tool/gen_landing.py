# Writes mnd_customer/web_static/{index,about/index,contact/index}.html.
# Optional helper: the generated HTML is committed and the build only copies it.
# Usage: python tool/gen_landing.py web_static
import json,os,sys
root=sys.argv[1]
UPDATED='2026-12-23'; UPDATED_H='23 December 2026'
PLAY='https://play.google.com/store/apps/details?id=com.mnd.mnd_customer'
DRIVER='https://play.google.com/store/apps/details?id=com.mnd.mnd_rider'
LEGAL='https://mnd-customer-legal.web.app'

def ic(d,s=24,w=2):
    return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{d}</svg>'
I_APPLE='<svg width="22" height="22" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M16.4 12.6c0-2.4 2-3.6 2.1-3.7-1.1-1.7-2.9-1.9-3.5-1.9-1.5-.2-2.9.9-3.7.9-.8 0-1.9-.9-3.2-.8-1.6 0-3.1 1-4 2.4-1.7 3-.4 7.4 1.2 9.8.8 1.2 1.8 2.5 3 2.4 1.2 0 1.7-.8 3.1-.8 1.5 0 1.9.8 3.2.8 1.3 0 2.2-1.2 3-2.4.9-1.4 1.3-2.7 1.3-2.8 0 0-2.5-1-2.5-3.9zM14 5.5c.7-.8 1.1-1.9 1-3-1 0-2.1.7-2.8 1.5-.6.7-1.2 1.8-1 2.9 1.1.1 2.1-.6 2.8-1.4z"/></svg>'
I_PLAY='<svg width="20" height="22" viewBox="0 0 20 22" aria-hidden="true"><path d="M1 1.2 11.3 11 1 20.8c-.3-.2-.5-.6-.5-1.1V2.3c0-.5.2-.9.5-1.1z" fill="#00d7fe"/><path d="m14.7 7.6-3.4 3.4L1 1.2c.2-.1.5-.2.8-.1.2 0 .4.1.6.2z" fill="#00f076"/><path d="M14.7 14.4 2.4 21.7c-.4.3-1 .3-1.4.1L11.3 11z" fill="#ff3a44"/><path d="m18.8 9.9-4.1-2.3-3.4 3.4 3.4 3.4 4.1-2.4c.8-.4.8-1.7 0-2.1z" fill="#ffd400"/></svg>'
I_ARROW=ic('<path d="M5 12h14M13 6l6 6-6 6"/>',20,2.4)
I_RIDE=ic('<circle cx="5.5" cy="17" r="3"/><circle cx="18.5" cy="17" r="3"/><path d="M5.5 17 9 9h5l4.5 8M14 9l-1-3h-2.5M9 9l3 8"/>',26)
I_SHOP=ic('<path d="M4 8h16l-1.2 11.1a2 2 0 0 1-2 1.9H7.2a2 2 0 0 1-2-1.9z"/><path d="M8.5 8V6.5a3.5 3.5 0 0 1 7 0V8"/>',26)
I_JOB=ic('<rect x="3" y="7" width="18" height="13" rx="2.5"/><path d="M8.5 7V5.5A1.5 1.5 0 0 1 10 4h4a1.5 1.5 0 0 1 1.5 1.5V7M3 12.5h18"/>',26)
I_FOOD=ic('<path d="M7 3v8M4.5 3v5a2.5 2.5 0 0 0 5 0V3M7 11v10M17 21V3c-2 0-3.5 2.5-3.5 6s1.5 4 3.5 4"/>',26)
I_PIN=ic('<path d="M12 21s-7-6.2-7-11.5a7 7 0 0 1 14 0C19 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/>',22)
I_TAG=ic('<path d="M3 12V4a1 1 0 0 1 1-1h8l9 9-9 9z"/><circle cx="7.5" cy="7.5" r="1.5"/>',22)
I_CHECK=ic('<path d="M5 12.5l4.5 4.5L19 7.5"/>',22)
I_KEY=ic('<rect x="4" y="10" width="16" height="11" rx="2.5"/><path d="M8 10V7a4 4 0 0 1 8 0v3M12 14.5v2.5"/>',22)
I_SHARE=ic('<path d="M12 3v12M8 7l4-4 4 4"/><path d="M6 11H5a1 1 0 0 0-1 1v8a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-8a1 1 0 0 0-1-1h-1"/>',26)
I_PLUS=ic('<rect x="3" y="3" width="18" height="18" rx="4"/><path d="M12 8v8M8 12h8"/>',26)
I_MAIL=ic('<rect x="3" y="5" width="18" height="14" rx="2.5"/><path d="m4 7 8 6 8-6"/>',26)
I_PHONE=ic('<path d="M5 4h3.5l1.5 4.5-2 1.5a11 11 0 0 0 6 6l1.5-2 4.5 1.5V19a2 2 0 0 1-2 2A17 17 0 0 1 3 6a2 2 0 0 1 2-2z"/>',26)
I_CHAT=ic('<path d="M4 5h16v11H9l-5 4z"/><path d="M8 9.5h8M8 12.5h5"/>',26)
I_MENU=ic('<path d="M4 7h16M4 12h16M4 17h16"/>',24)
I_X=ic('<path d="M6 6l12 12M18 6 6 18"/>',24)

CSS="""@font-face{font-family:J;src:url(/fonts/jakarta-regular.woff2) format("woff2");font-weight:400;font-display:swap}
@font-face{font-family:J;src:url(/fonts/jakarta-extrabold.woff2) format("woff2");font-weight:800;font-display:swap}
:root{--o:#ff8a00;--od:#c2410c;--ink:#1a1410;--ink2:#4a3f37;--mute:#6b5d52;--line:#f0e2d3;--bg:#fffaf4;--card:#fff;--r:14px}
*{box-sizing:border-box}html{-webkit-text-size-adjust:100%;scroll-behavior:smooth}
body{margin:0;font:16px/1.6 J,system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;color:var(--ink);background:var(--bg);-webkit-font-smoothing:antialiased}
img,svg{display:block}a{color:var(--od);text-underline-offset:3px}
:focus-visible{outline:3px solid var(--ink);outline-offset:3px;border-radius:6px}
.w{max-width:1120px;margin:0 auto;padding:0 20px}
.skip{position:absolute;left:-999px;top:8px;background:var(--ink);color:#fff;padding:10px 14px;border-radius:10px;z-index:99}.skip:focus{left:8px}
/* header */
.hd{position:sticky;top:0;z-index:50;background:rgba(255,250,244,.82);-webkit-backdrop-filter:saturate(1.6) blur(14px);backdrop-filter:saturate(1.6) blur(14px);border-bottom:1px solid transparent;transition:border-color .2s,box-shadow .2s}
.hd.sc{border-color:var(--line);box-shadow:0 6px 24px -18px rgba(60,30,0,.5)}
.hd .w{display:flex;align-items:center;gap:16px;height:68px}
.brand{display:flex;align-items:center;gap:10px;font-weight:800;color:var(--ink);text-decoration:none;font-size:19px;letter-spacing:-.02em;margin-right:auto}
.brand img{border-radius:10px}
.nav{display:flex;align-items:center;gap:4px}
.nav a{color:var(--ink2);text-decoration:none;font-weight:800;font-size:15px;padding:10px 14px;border-radius:10px;transition:background .15s,color .15s}
.nav a:hover{background:#fff0de;color:var(--ink)}.nav a.btn,.nav a.btn:hover{color:#fff;background:linear-gradient(180deg,#e8590c,var(--od))}.nav a[aria-current]{color:var(--od)}
.mb{display:none;background:none;border:0;color:var(--ink);width:44px;height:44px;border-radius:12px;align-items:center;justify-content:center;cursor:pointer}
.mb:hover{background:#fff0de}.mb .x{display:none}.mb[aria-expanded=true] .x{display:block}.mb[aria-expanded=true] .m{display:none}
/* buttons */
.btn{--h:52px;display:inline-flex;align-items:center;justify-content:center;gap:10px;min-height:var(--h);padding:0 24px;border-radius:var(--r);font:800 16px/1 J,system-ui,sans-serif;letter-spacing:-.01em;text-decoration:none;cursor:pointer;border:0;transition:transform .15s cubic-bezier(.2,.8,.2,1),box-shadow .2s,background .2s;-webkit-tap-highlight-color:transparent;white-space:nowrap}
.btn:hover{transform:translateY(-2px)}.btn:active{transform:translateY(0) scale(.98)}
.btn svg{flex:none}
.bp{background:linear-gradient(180deg,#e8590c,var(--od));color:#fff;box-shadow:0 1px 0 rgba(255,255,255,.35) inset,0 10px 24px -10px rgba(194,65,12,.8)}
.bp:hover{box-shadow:0 1px 0 rgba(255,255,255,.35) inset,0 16px 30px -12px rgba(194,65,12,.9)}
.bp .ar{transition:transform .2s}.bp:hover .ar{transform:translateX(4px)}
.bd{background:var(--ink);color:#fff;box-shadow:0 10px 24px -14px rgba(26,20,16,.9)}.bd:hover{background:#000}
.bg{background:#fff;color:var(--ink);box-shadow:0 0 0 1.5px var(--line) inset}.bg:hover{box-shadow:0 0 0 1.5px #e7c9a8 inset,0 10px 20px -14px rgba(60,30,0,.5)}
.sm{--h:44px;padding:0 18px;font-size:15px;border-radius:12px}
.badge{display:inline-flex;align-items:center;gap:10px;text-align:left;line-height:1.1}
.badge small{display:block;font:400 11px/1.2 J,system-ui,sans-serif;letter-spacing:.02em;opacity:.85}.badge b{display:block;font-size:17px}
.cta{display:flex;flex-wrap:wrap;gap:12px}
/* hero */
.hero{position:relative;overflow:hidden;padding:56px 0 72px}
.hero:before{content:"";position:absolute;inset:-20% -10% auto auto;width:720px;height:720px;background:radial-gradient(closest-side,rgba(255,138,0,.34),rgba(255,138,0,0));pointer-events:none}
.hero:after{content:"";position:absolute;left:-180px;bottom:-220px;width:520px;height:520px;background:radial-gradient(closest-side,rgba(255,196,120,.38),rgba(255,196,120,0));pointer-events:none}
.hg{position:relative;z-index:1;display:grid;grid-template-columns:1.1fr .9fr;gap:48px;align-items:center}
.pill{display:inline-flex;align-items:center;gap:8px;background:#fff;border:1px solid var(--line);border-radius:999px;padding:6px 14px 6px 8px;font-size:14px;font-weight:800;color:var(--ink2);margin:0 0 20px}
.pill i{width:22px;height:22px;border-radius:50%;background:#16a34a;display:grid;place-items:center;color:#fff;font-style:normal;font-size:12px}
.eb2{display:inline-flex;align-items:center;gap:8px;margin:0 0 18px;font-size:13px;font-weight:800;letter-spacing:.08em;text-transform:uppercase;color:var(--od)}
.eb2 .dot{width:8px;height:8px;border-radius:50%;background:var(--o);box-shadow:0 0 0 4px rgba(255,138,0,.2)}
.hero .eb2{display:flex;justify-content:center}.hero h1{text-align:center}.hero .lead{text-align:center;margin-left:auto;margin-right:auto}
.svc{display:grid;grid-template-columns:repeat(3,1fr);gap:10px;max-width:520px;margin:0 0 24px}
.svc a{display:flex;flex-direction:column;align-items:flex-start;gap:8px;padding:14px;border-radius:16px;background:rgba(255,255,255,.8);border:1px solid var(--line);color:var(--ink);font-weight:800;font-size:14px;text-decoration:none;transition:transform .15s,border-color .2s}
.svc a:hover{transform:translateY(-2px);border-color:var(--o)}
.svc b{width:38px;height:38px;border-radius:11px;display:grid;place-items:center;background:#fff1e0;color:var(--od)}
.svc svg{width:20px;height:20px}
h1{font-size:clamp(36px,6.4vw,64px);line-height:1.04;letter-spacing:-.035em;margin:0 0 20px;font-weight:800}
h1 em{font-style:normal;background:linear-gradient(90deg,#e8590c,#ff8a00);-webkit-background-clip:text;background-clip:text;color:transparent}
.lead{font-size:clamp(17px,2vw,19px);color:var(--ink2);max-width:560px;margin:0 0 28px}
.trust{display:flex;flex-wrap:wrap;gap:8px 20px;margin:24px 0 0;padding:0;list-style:none;font-size:14px;color:var(--mute);font-weight:800}
.trust li{display:flex;align-items:center;gap:6px}.trust svg{color:#16a34a}
/* phone mockup */
.ph{position:relative;justify-self:center;width:290px;height:580px;border-radius:46px;background:#16110d;padding:11px;box-shadow:0 0 0 2px #3a2f27 inset,0 40px 80px -30px rgba(80,35,0,.55),0 18px 36px -18px rgba(0,0,0,.4);animation:fl 7s ease-in-out infinite}
.ph:before{content:"";position:absolute;top:20px;left:50%;width:92px;height:26px;margin-left:-46px;background:#16110d;border-radius:20px;z-index:3}
.scr{position:relative;height:100%;border-radius:36px;overflow:hidden;background:#f3ede4}
.map{position:absolute;inset:0;height:66%}
.sheet{position:absolute;left:0;right:0;bottom:0;background:#fff;border-radius:24px 24px 0 0;padding:16px 16px 18px;box-shadow:0 -10px 30px -12px rgba(0,0,0,.25)}
.sheet .gr{width:36px;height:4px;border-radius:4px;background:#e5ddd4;margin:0 auto 12px}
.sheet .t{font-weight:800;font-size:15px;margin:0 0 10px}
.vs{display:grid;grid-template-columns:repeat(3,1fr);gap:8px;margin-bottom:12px}
.v{border:1.5px solid #efe6dc;border-radius:12px;padding:8px 6px;text-align:center;font-size:11px;color:var(--mute);line-height:1.3}
.v b{display:block;color:var(--ink);font-size:13px}.v.on{border-color:var(--o);background:#fff6eb}
.go{display:flex;justify-content:space-between;align-items:center;background:var(--od);color:#fff;border-radius:12px;padding:12px 14px;font-weight:800;font-size:14px}
.chip{position:absolute;z-index:2;display:flex;align-items:center;gap:8px;background:#fff;border-radius:14px;padding:10px 14px;font-size:13px;font-weight:800;box-shadow:0 16px 32px -16px rgba(60,30,0,.45);white-space:nowrap}
.chip span{display:grid;place-items:center;width:30px;height:30px;border-radius:9px;background:#fff0de;color:var(--od)}
.c1{left:-60px;top:110px;animation:fl 6s ease-in-out -2s infinite}.c2{right:-44px;top:300px;animation:fl 8s ease-in-out -4s infinite}
@keyframes fl{50%{transform:translateY(-10px)}}
/* sections */
section{padding:72px 0}
.eb{display:inline-block;font-size:13px;font-weight:800;letter-spacing:.08em;text-transform:uppercase;color:var(--od);margin:0 0 10px}
h2{font-size:clamp(28px,4vw,40px);line-height:1.12;letter-spacing:-.03em;margin:0 0 14px;font-weight:800}
.sub{color:var(--ink2);max-width:620px;margin:0 0 36px;font-size:17px}
h3{font-size:19px;letter-spacing:-.015em;margin:0 0 8px;font-weight:800}
.cards{display:grid;gap:16px;grid-template-columns:repeat(4,1fr)}
.card{position:relative;background:var(--card);border:1px solid var(--line);border-radius:22px;padding:24px;transition:transform .2s,box-shadow .2s,border-color .2s}
.card:hover{transform:translateY(-4px);border-color:#f1cfa8;box-shadow:0 22px 40px -26px rgba(80,35,0,.45)}
.card p{margin:0;color:var(--ink2);font-size:15px}
.ico{display:grid;place-items:center;width:52px;height:52px;border-radius:16px;background:linear-gradient(140deg,#ffb347,#e8590c);color:#fff;margin-bottom:18px;box-shadow:0 10px 20px -10px rgba(232,89,12,.8)}
.card.soon{background:repeating-linear-gradient(135deg,#fff,#fff 12px,#fffaf3 12px,#fffaf3 24px);border-style:dashed}
.card.soon .ico{background:#f3e7da;color:#9a6a3f;box-shadow:none}
.tag{display:inline-block;font-size:12px;font-weight:800;background:#fef3c7;color:#78350f;border-radius:999px;padding:3px 10px;margin-bottom:10px}
.vt{display:flex;flex-wrap:wrap;gap:6px;margin-top:14px;padding:0;list-style:none}.vt li{font-size:12px;font-weight:800;color:var(--ink2);background:#fff4e6;border-radius:8px;padding:4px 10px}
.alt{background:#fff;border-block:1px solid var(--line)}
.steps4{counter-reset:s;display:grid;grid-template-columns:repeat(4,1fr);gap:16px;padding:0;margin:0;list-style:none}
.steps4 li{counter-increment:s;position:relative;padding:24px;border-radius:22px;background:var(--bg);border:1px solid var(--line)}
.steps4 li:before{content:counter(s,decimal-leading-zero);display:block;font-weight:800;font-size:36px;letter-spacing:-.04em;line-height:1;color:transparent;-webkit-text-stroke:1.5px var(--od);margin-bottom:14px}
.steps4 svg{position:absolute;right:20px;top:24px;color:var(--o)}
.steps4 p{margin:0;color:var(--ink2);font-size:15px}
/* iOS band */
.ios{position:relative;overflow:hidden;border-radius:32px;background:radial-gradient(120% 140% at 100% 0,#ff8a00 0,#e8590c 38%,#7c2d12 100%);color:#fff;padding:48px;display:grid;grid-template-columns:1.2fr 1fr;gap:40px;align-items:center}
.ios:after{content:"";position:absolute;right:-90px;bottom:-90px;width:300px;height:300px;border-radius:50%;border:40px solid rgba(255,255,255,.07)}
.ios h2{color:#fff}.ios .eb{color:#ffe1bf}.ios p{color:#fff3e6;margin:0 0 28px;font-size:17px;max-width:520px}
.ios .bg{box-shadow:none}.ios .bd{background:#1a1410}
.isteps{position:relative;z-index:1;list-style:none;margin:0;padding:0;display:grid;gap:12px}
.isteps li{display:flex;gap:14px;align-items:center;background:rgba(255,255,255,.12);border:1px solid rgba(255,255,255,.2);border-radius:18px;padding:14px 16px;font-size:15px}
.isteps span{display:grid;place-items:center;flex:none;width:44px;height:44px;border-radius:12px;background:#fff;color:var(--od)}
/* driver strip */
.drv{display:flex;flex-wrap:wrap;gap:24px;align-items:center;justify-content:space-between;background:var(--ink);color:#f5ede4;border-radius:28px;padding:36px 40px}
.drv h2{color:#fff;font-size:clamp(24px,3vw,30px);margin:0 0 6px}.drv p{margin:0;color:#d6c8bb}
/* inner pages */
.ph2{position:relative;overflow:hidden;padding:56px 0 40px}
.ph2:before{content:"";position:absolute;right:-160px;top:-260px;width:620px;height:620px;background:radial-gradient(closest-side,rgba(255,138,0,.28),rgba(255,138,0,0))}
.ph2 .w{position:relative}.ph2 h1{font-size:clamp(34px,5.4vw,54px)}
.prose{max-width:760px}.prose h2{font-size:clamp(22px,3vw,28px);margin:40px 0 12px}.prose p,.prose li{color:var(--ink2)}
.list{display:grid;gap:12px;padding:0;margin:0;list-style:none}
.list li{display:flex;gap:14px;align-items:flex-start;background:#fff;border:1px solid var(--line);border-radius:18px;padding:16px 18px}
.list li .ico{width:44px;height:44px;border-radius:12px;margin:0;flex:none}
.list b{color:var(--ink)}
.ct{display:grid;grid-template-columns:repeat(3,1fr);gap:16px}
.ct a.card{text-decoration:none;color:inherit;display:block}
.ct .v2{font-weight:800;color:var(--od);word-break:break-word;margin-top:6px}
.upd{color:var(--mute);font-size:14px;margin:48px 0 0}
/* footer */
.ft{background:#120d09;color:#cbbcae;margin-top:72px;font-size:15px}
.ft .w{padding-top:56px;padding-bottom:28px}
.fg{display:grid;grid-template-columns:1.4fr 1fr 1fr 1fr;gap:32px}
.ft .brand{color:#fff;margin:0 0 14px}.ft p{margin:0;max-width:300px}
.ft h3{color:#fff;font-size:14px;letter-spacing:.06em;text-transform:uppercase;margin:4px 0 12px}
.ft ul{list-style:none;margin:0;padding:0}.ft li a{display:inline-block;padding:7px 0;color:#cbbcae;text-decoration:none}.ft li a:hover{color:#fff}
.ft :focus-visible{outline-color:#fff}
.fb{display:flex;flex-wrap:wrap;justify-content:space-between;gap:8px;border-top:1px solid #2c221b;margin-top:40px;padding-top:20px;font-size:14px;color:#a8988a}
/* dialog */
button.btn{font-family:J,system-ui,sans-serif}[hidden]{display:none!important}
dialog{border:0;border-radius:26px;padding:28px;max-width:440px;width:calc(100% - 32px);color:var(--ink);box-shadow:0 40px 80px -20px rgba(0,0,0,.5)}
dialog::backdrop{background:rgba(26,20,16,.55);-webkit-backdrop-filter:blur(4px);backdrop-filter:blur(4px)}
dialog[open]{animation:pop .22s cubic-bezier(.2,.8,.2,1)}@keyframes pop{from{opacity:0;transform:translateY(12px) scale(.97)}}
dialog h2{font-size:22px;margin:0 0 14px;letter-spacing:-.02em}
.dsteps{list-style:none;padding:0;margin:0 0 16px;display:grid;gap:10px}
.dsteps li{display:block;background:var(--bg);border:1px solid var(--line);border-radius:16px;padding:12px}
.dsteps li p{display:flex;gap:10px;align-items:center;line-height:1.35;margin:0 0 10px;font-size:15px}
.dsteps li span.n{display:grid;place-items:center;flex:none;width:28px;height:28px;border-radius:50%;background:var(--o);color:#fff;font-weight:800;font-size:14px}
.dsteps img{display:block;width:100%;height:auto;border-radius:10px}
dialog{max-height:90vh;overflow:auto}
.note{font-size:14px;color:var(--mute);margin:0 0 18px}dialog .btn{width:100%}
/* reveal */
.rv{opacity:0;transform:translateY(18px);transition:opacity .6s ease,transform .6s cubic-bezier(.2,.8,.2,1)}.rv.in{opacity:1;transform:none}
@media (prefers-reduced-motion:reduce){*,*:before,*:after{animation:none!important;transition:none!important;scroll-behavior:auto!important}.rv{opacity:1;transform:none}}
/* responsive */
@media (max-width:960px){.hg{grid-template-columns:1fr;gap:56px}.ph{width:260px;height:520px}.c1{left:-40px}.c2{right:-30px}
.cards,.steps4{grid-template-columns:repeat(2,1fr)}.ios{grid-template-columns:1fr;padding:36px 28px}.fg{grid-template-columns:1fr 1fr}.ct{grid-template-columns:1fr}}
@media (max-width:720px){.mb{display:flex}.nav{position:absolute;top:68px;left:0;right:0;flex-direction:column;align-items:stretch;gap:2px;background:#fffaf4;border-bottom:1px solid var(--line);padding:8px 16px 16px;box-shadow:0 20px 30px -20px rgba(60,30,0,.4);display:none}
.nav.op{display:flex}.nav a{padding:14px 12px;font-size:17px}.nav .btn{margin-top:8px}.hd .hb{display:none}
section{padding:56px 0}.hero{padding:36px 0 56px}}
@media (max-width:560px){.cards,.steps4{grid-template-columns:1fr}.cta .btn{flex:1 1 100%}.c1{left:-24px;top:80px}.c2{right:-20px}.ios{border-radius:24px;padding:28px 20px}.drv{padding:28px 22px;border-radius:22px}.drv .btn{width:100%}.fg{grid-template-columns:1fr}}"""

DIALOG=f'''<dialog id="ios-dlg" aria-labelledby="ios-t"><h2 id="ios-t">Add BRUM to your iPhone home screen</h2><p id="ios-desk" class="note" hidden>Open <b>mnd.lk</b> on your iPhone or iPad, tap Download for iOS, then follow these steps.</p><ol class="dsteps"><li><p><span class="n">1</span><span>Tap the <b>menu</b> icon in the address bar.</span></p><img src="/img/ios-1.webp" width="750" height="151" alt="Safari address bar with the menu button highlighted" loading="lazy"></li><li><p><span class="n">2</span><span>Tap <b>Share</b>.</span></p><img src="/img/ios-2.webp" width="750" height="120" alt="Safari menu with the Share option" loading="lazy"></li><li><p><span class="n">3</span><span>Tap <b>Add to Home Screen</b>, then <b>Add</b>.</span></p><img src="/img/ios-3.webp" width="750" height="159" alt="Share sheet with the Add to Home Screen option" loading="lazy"></li></ol><p class="note">Then open BRUM from your home screen. Use Safari for the best result.</p><form method="dialog"><button class="btn bp" type="submit">Got it</button></form></dialog>'''

JS='''<script>(function(){var u=navigator.userAgent,ios=/iPad|iPhone|iPod/.test(u)||(navigator.platform==="MacIntel"&&navigator.maxTouchPoints>1),and=/Android/i.test(u),d=document.getElementById("ios-dlg"),bs=document.querySelectorAll("[data-ios]"),sa=navigator.standalone||matchMedia("(display-mode: standalone)").matches;
for(var i=0;i<bs.length;i++){if(sa){bs[i].hidden=true;continue}bs[i].onclick=function(){if(and&&!ios){location.href="'''+PLAY+'''";return}document.getElementById("ios-desk").hidden=ios;d.showModal()}}
var h=document.querySelector(".hd"),m=document.querySelector(".mb"),n=document.getElementById("nav");
addEventListener("scroll",function(){h.classList.toggle("sc",scrollY>8)},{passive:true});
m.onclick=function(){var o=m.getAttribute("aria-expanded")!=="true";m.setAttribute("aria-expanded",o);m.setAttribute("aria-label",o?"Close menu":"Open menu");n.classList.toggle("op",o)};
addEventListener("keydown",function(e){if(e.key==="Escape"&&n.classList.contains("op")){m.click();m.focus()}});
var r=document.querySelectorAll(".rv");if("IntersectionObserver"in window&&!matchMedia("(prefers-reduced-motion: reduce)").matches){var io=new IntersectionObserver(function(es){es.forEach(function(e){if(e.isIntersecting){e.target.classList.add("in");io.unobserve(e.target)}})},{rootMargin:"0px 0px -8% 0px"});r.forEach(function(x){io.observe(x)})}else r.forEach(function(x){x.classList.add("in")})})()</script>'''

def b_open(cls='bp',txt='Book a ride'): return f'<a class="btn {cls}" href="/app">{txt}<span class="ar">{I_ARROW}</span></a>'
def b_ios(cls='bd'): return f'<button type="button" class="btn {cls} badge" data-ios>{I_APPLE}<span><small>Add to Home Screen</small><b>Download for iOS</b></span></button>'
def b_play(cls='bg',url=PLAY,small='Get it on',big='Google Play'): return f'<a class="btn {cls} badge" href="{url}" rel="noopener">{I_PLAY}<span><small>{small}</small><b>{big}</b></span></a>'

AC=' aria-current="page"'
def page(path,title,desc,main,cur):
    url='https://mnd.lk'+path
    org={"@context":"https://schema.org","@type":"Organization","name":"BRUM Delivery","url":"https://mnd.lk/","logo":"https://mnd.lk/icons/Icon-512.png","email":"masterndelivery111@gmail.com","telephone":"+94 77 637 6869","areaServed":"LK","sameAs":[PLAY]}
    nav=''.join(f'<a href="{h}"{AC if c==cur else ""}>{t}</a>' for h,t,c in [('/','Home','h'),('/about/','About','a'),('/contact/','Contact','c')])
    pre='<link rel="preload" href="/fonts/jakarta-extrabold.woff2" as="font" type="font/woff2" crossorigin>'
    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<script>if(location.hash.indexOf("#/")===0)location.replace("/app"+location.hash)</script>
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="description" content="{desc}">
<link rel="canonical" href="{url}">
<meta name="theme-color" content="#FF8A00">
<meta property="og:type" content="website">
<meta property="og:site_name" content="BRUM Delivery">
<meta property="og:title" content="{title}">
<meta property="og:description" content="{desc}">
<meta property="og:url" content="{url}">
<meta property="og:image" content="https://mnd.lk/img/og.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image">
<link rel="icon" type="image/png" href="/favicon.png">
<link rel="manifest" href="/manifest.json">
<link rel="apple-touch-icon" sizes="180x180" href="/apple-touch-icon.png">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="mobile-web-app-capable" content="yes">
<meta name="apple-mobile-web-app-title" content="BRUM">
<meta name="apple-mobile-web-app-status-bar-style" content="default">
{pre}
<style>{CSS}</style>
<script type="application/ld+json">{json.dumps(org,separators=(',',':'))}</script>
</head>
<body>
<a class="skip" href="#main">Skip to content</a>
<header class="hd"><div class="w">
<a class="brand" href="/"><img src="/img/brum-logo.webp" width="38" height="38" alt="BRUM Delivery logo">BRUM</a>
<nav class="nav" id="nav" aria-label="Main">{nav}<a class="btn bp sm" href="/app">Open the app</a></nav>
<button class="mb" type="button" aria-expanded="false" aria-controls="nav" aria-label="Open menu"><span class="m">{I_MENU}</span><span class="x">{I_X}</span></button>
</div></header>
<main id="main">
{main}
</main>
<footer class="ft"><div class="w">
<div class="fg">
<div><a class="brand" href="/"><img src="/img/brum-logo.webp" width="38" height="38" alt="BRUM Delivery logo">BRUM Delivery</a><p>Rides, local shop delivery and jobs, in one app.</p></div>
<div><h3>BRUM</h3><ul><li><a href="/about/">About BRUM</a></li><li><a href="/contact/">Contact us</a></li><li><a href="/app">Open the app</a></li></ul></div>
<div><h3>Get the app</h3><ul><li><a href="{PLAY}" rel="noopener">BRUM on Google Play</a></li><li><a href="{DRIVER}" rel="noopener">BRUM Driver</a></li><li><a href="/app">BRUM on the web</a></li></ul></div>
<div><h3>Legal</h3><ul><li><a href="{LEGAL}/privacy">Privacy policy</a></li><li><a href="{LEGAL}/terms">Terms of service</a></li><li><a href="{LEGAL}/refund">Refund policy</a></li></ul></div>
</div>
<div class="fb"><span>© 2026 BRUM Delivery.</span><span>Last updated: <time datetime="{UPDATED}">{UPDATED_H}</time></span></div>
</div></footer>
{DIALOG}
{JS}
</body>
</html>
"""

MAP='''<svg class="map" viewBox="0 0 268 380" preserveAspectRatio="xMidYMid slice" aria-hidden="true"><rect width="268" height="380" fill="#f3ede4"/><path d="M-10 90 280 40M-10 230 280 170M60 -10 110 400M190 -10 170 400" stroke="#fff" stroke-width="14"/><path d="M-10 300 280 280M20 -10 0 400" stroke="#fff" stroke-width="8"/><rect x="128" y="70" width="40" height="60" rx="6" fill="#dff0d8"/><rect x="20" y="250" width="60" height="40" rx="6" fill="#dff0d8"/><path d="M82 300C90 240 120 220 150 200S180 140 178 96" fill="none" stroke="#c2410c" stroke-width="5" stroke-linecap="round" stroke-dasharray="1 0"/><circle cx="82" cy="300" r="9" fill="#fff" stroke="#1a1410" stroke-width="4"/><path d="M178 70a16 16 0 0 1 16 16c0 12-16 26-16 26s-16-14-16-26a16 16 0 0 1 16-16z" fill="#c2410c"/><circle cx="178" cy="86" r="5" fill="#fff"/></svg>'''

home=f'''<section class="hero"><div class="w hg">
<div>
<p class="eb2"><span class="dot"></span>Rides · Shops · Jobs</p>
<h1>Go anywhere. <em>Get anything.</em></h1>
<p class="lead">Book a tuk, bike or car, order from shops near you, or find local work. All from one app.</p>
<div class="cta">{b_open()}{b_ios()}{b_play()}</div>
<ul class="trust"><li>{I_CHECK}Fare shown before you book</li><li>{I_CHECK}Live driver tracking</li><li>{I_CHECK}Pay in cash</li></ul>
</div>
<div class="ph" role="img" aria-label="The BRUM app booking a ride: a map with the route, and a choice of bike, tuk or car with the fare">
<div class="chip c1"><span>{I_PIN}</span>Driver is 3 min away</div>
<div class="chip c2"><span>{I_TAG}</span>Fare before you ride</div>
<div class="scr">{MAP}<div class="sheet"><div class="gr"></div><p class="t">Choose a ride</p><div class="vs"><div class="v">{I_RIDE.replace('width="26" height="26"','width="20" height="20" style="margin:0 auto 2px"')}<b>Bike</b></div><div class="v on"><b>Tuk</b>Popular</div><div class="v"><b>Car</b>Comfort</div></div><div class="go"><span>Confirm tuk</span>{I_ARROW}</div></div></div>
</div>
</div></section>

<section id="services"><div class="w">
<p class="eb">What you can do</p>
<h2>One app for getting around and getting things</h2>
<p class="sub">Book a ride, get something from a local shop, or find work nearby, without switching apps.</p>
<div class="cards">
<article class="card rv"><div class="ico">{I_RIDE}</div><h3>Book a ride</h3><p>Choose a bike, tuk or car, see the fare before you confirm, and track your driver live on the map.</p><ul class="vt"><li>Bike</li><li>Tuk</li><li>Car</li></ul></article>
<article class="card rv"><div class="ico">{I_SHOP}</div><h3>Order from local shops</h3><p>Browse nearby shops, pay cash on delivery (card payments coming soon), and follow your rider to your door.</p></article>
<article class="card rv"><div class="ico">{I_JOB}</div><h3>Find or post jobs</h3><p>Browse local job posts, save the ones you like and apply in the app. Employers can post jobs too.</p></article>
<article class="card soon rv"><div class="ico">{I_FOOD}</div><span class="tag">Coming soon</span><h3>Food and grocery</h3><p>Restaurant food and grocery ordering are on the way.</p></article>
</div></div></section>

<section class="alt" id="how"><div class="w">
<p class="eb">How it works</p>
<h2>How booking a ride works</h2>
<p class="sub">From opening the app to arriving, in four steps.</p>
<ol class="steps4">
<li class="rv">{I_PIN}<h3>Set your trip</h3><p>Open the app and set your pickup and drop-off.</p></li>
<li class="rv">{I_TAG}<h3>Check the fare</h3><p>Pick a vehicle and check the fare.</p></li>
<li class="rv">{I_CHECK}<h3>Confirm</h3><p>Confirm, and a nearby driver accepts.</p></li>
<li class="rv">{I_KEY}<h3>Ride and pay</h3><p>Share your start PIN with the driver, ride, and pay in cash. Card payments are coming soon.</p></li>
</ol></div></section>

<section id="ios"><div class="w"><div class="ios rv">
<div><p class="eb">On iPhone</p><h2>Put BRUM on your iPhone home screen</h2><p>There's no App Store download needed. Add BRUM from Safari and it opens full screen, like any other app.</p><div class="cta">{b_ios('bg')}{b_open('bd','Open in browser')}</div></div>
<ol class="isteps"><li><span>{I_SHARE}</span>Tap Share in Safari</li><li><span>{I_PLUS}</span>Choose Add to Home Screen</li><li><span>{ic('<path d="M5 12l5 5 9-10"/>',26)}</span>Tap Add, then open BRUM</li></ol>
</div></div></section>

<section style="padding-top:0"><div class="w"><div class="drv rv">
<div><h2>Drive or deliver with BRUM</h2><p>Drivers and delivery riders use the separate BRUM Driver app.</p></div>
{b_play('bg',DRIVER,'Get BRUM Driver on','Google Play')}
</div>
<p class="upd">Questions? Read <a href="/about/">more about BRUM</a> or <a href="/contact/">contact our support team</a>.</p>
</div></section>'''

def inner(eb,h1,lead,body):
    return f'''<section class="ph2"><div class="w"><p class="eb">{eb}</p><h1>{h1}</h1><p class="lead">{lead}</p></div></section>
<div class="w prose">{body}</div>'''

about=inner('About us','About BRUM Delivery','BRUM Delivery is a local services platform. One app lets customers book rides, order from local shops and find jobs, and a separate driver app connects them with local riders and drivers.',f'''
<h2>What BRUM offers</h2>
<ul class="list"><li><span class="ico">{I_RIDE}</span><span><b>Rides:</b> bike, tuk and car rides with an upfront fare and live tracking.</span></li><li><span class="ico">{I_SHOP}</span><span><b>Shop delivery:</b> orders from local shops, paid cash on delivery. Card payments are coming soon.</span></li><li><span class="ico">{I_JOB}</span><span><b>Jobs:</b> local job listings that anyone can browse and employers can post.</span></li><li><span class="ico">{I_FOOD}</span><span><b>Food and grocery:</b> coming soon.</span></li></ul>
<h2>Who uses BRUM</h2>
<p>Customers use the BRUM app on Android, or on iPhone and computers at <a href="/app">mnd.lk/app</a>. Shop owners manage orders in the BRUM shop app, and drivers and riders use BRUM Driver.</p>
<h2>Your data and payments</h2>
<p>How we handle your data is set out in our <a href="{LEGAL}/privacy">privacy policy</a>. Our <a href="{LEGAL}/terms">terms of service</a> and <a href="{LEGAL}/refund">refund policy</a> explain payments and refunds.</p>
<div class="cta" style="margin-top:32px">{b_open()}{b_ios()}{b_play()}</div>''')

contact=inner('Contact','Contact BRUM Delivery','You can reach BRUM Delivery support by email or phone. For a problem with an order or a ride, you can also use support chat inside the app.',f'''
<h2>Support</h2>
<div class="ct">
<a class="card" href="mailto:masterndelivery111@gmail.com"><div class="ico">{I_MAIL}</div><h3>Email</h3><p class="v2">masterndelivery111@gmail.com</p></a>
<a class="card" href="tel:+94776376869"><div class="ico">{I_PHONE}</div><h3>Phone</h3><p class="v2">+94 77 637 6869</p></a>
<a class="card" href="/app"><div class="ico">{I_CHAT}</div><h3>In the app</h3><p class="v2">Open the BRUM app and go to Support</p></a>
</div>
<h2>Drivers and shops</h2>
<p>Want to drive or deliver? Download <a href="{DRIVER}" rel="noopener">BRUM Driver on Google Play</a>. If you have a shop and want to sell on BRUM, email us with your shop name and location.</p>
<h2>Delete your account</h2>
<p>To delete a driver account, see <a href="{LEGAL}/rider-delete">how to delete a BRUM Driver account</a>.</p>''')

for path,args in {'/':("BRUM Delivery – Rides, Shop Delivery and Jobs in One App","Book a tuk, bike or car, order from local shops, and find local jobs in one app. On Android, iPhone and the web.",home,'h'),
 '/about/':("About BRUM Delivery – Local Services App","BRUM Delivery is an app for rides, local shop delivery and jobs, with a separate app for drivers and riders.",about,'a'),
 '/contact/':("Contact BRUM Delivery Support","Contact BRUM Delivery by email or phone, or use support chat in the app.",contact,'c')}.items():
    out=os.path.join(root,path.strip('/'),'index.html')
    open(out,'w',encoding='utf-8',newline='\n').write(page(path,*args))
