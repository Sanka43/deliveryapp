import json,os,sys
root=sys.argv[1]
UPDATED='2026-12-23'; UPDATED_H='23 December 2026'
PLAY='https://play.google.com/store/apps/details?id=com.mnd.mnd_customer'
LEGAL='https://mnd-customer-legal.web.app'
CSS="""@font-face{font-family:J;src:url(/fonts/jakarta-regular.woff2) format("woff2");font-weight:400;font-display:swap}
@font-face{font-family:J;src:url(/fonts/jakarta-extrabold.woff2) format("woff2");font-weight:800;font-display:swap}
*{box-sizing:border-box}html{-webkit-text-size-adjust:100%}body{margin:0;font:16px/1.6 J,system-ui,-apple-system,"Segoe UI",Roboto,sans-serif;color:#1c1917;background:#fffaf5}
a{color:#b45309}a:focus-visible,.btn:focus-visible{outline:3px solid #1c1917;outline-offset:2px}
.w{max-width:960px;margin:0 auto;padding:0 20px}
header{border-bottom:1px solid #f1e4d6;background:#fff}header .w{display:flex;align-items:center;justify-content:space-between;gap:12px;min-height:64px;flex-wrap:wrap}
.brand{display:flex;align-items:center;gap:10px;font-weight:800;color:#1c1917;text-decoration:none;font-size:18px}
nav a{margin-left:16px;color:#44403c;text-decoration:none;font-weight:800;font-size:15px;display:inline-block;padding:10px 0}nav a:first-child{margin-left:0}
h1{font-size:clamp(30px,6vw,46px);line-height:1.15;letter-spacing:-.02em;margin:40px 0 16px;font-weight:800}
h2{font-size:24px;letter-spacing:-.01em;margin:40px 0 12px;font-weight:800}h3{font-size:18px;margin:0 0 6px;font-weight:800}
.lead{font-size:19px;color:#44403c;max-width:680px}
.cta{display:flex;flex-wrap:wrap;gap:12px;margin:24px 0 8px}
.btn{display:inline-block;padding:13px 22px;border-radius:12px;font-weight:800;text-decoration:none;min-height:48px}
.p{background:#c2410c;color:#fff}.s{background:#fff;color:#1c1917;border:2px solid #1c1917}
.grid{display:grid;gap:16px;grid-template-columns:repeat(auto-fit,minmax(220px,1fr))}
.card{background:#fff;border:1px solid #f1e4d6;border-radius:16px;padding:20px}.card p{margin:0;color:#44403c}
.tag{display:inline-block;font-size:13px;font-weight:800;background:#fef3c7;color:#78350f;border-radius:999px;padding:2px 10px;margin-left:6px;vertical-align:middle}
ol,ul{padding-left:22px}li{margin:4px 0}
footer{margin-top:56px;border-top:1px solid #f1e4d6;background:#fff;font-size:14px;color:#57534e}footer .w{padding-top:24px;padding-bottom:32px}
footer a{color:#57534e;margin-right:14px;display:inline-block;padding:6px 0}"""
def page(path,title,desc,h1,body,crumb):
    url='https://mnd.lk'+path
    org={"@context":"https://schema.org","@type":"Organization","name":"BRUM Delivery","url":"https://mnd.lk/","logo":"https://mnd.lk/icons/Icon-512.png","email":"masterndelivery111@gmail.com","telephone":"+94 77 637 6869","areaServed":"LK","sameAs":[PLAY]}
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
<link rel="preload" href="/fonts/jakarta-extrabold.woff2" as="font" type="font/woff2" crossorigin>
<style>{CSS}</style>
<script type="application/ld+json">{json.dumps(org,separators=(',',':'))}</script>
</head>
<body>
<header><div class="w">
<a class="brand" href="/"><img src="/img/brum-logo.webp" width="36" height="36" alt="BRUM Delivery logo">BRUM Delivery</a>
<nav aria-label="Main"><a href="/">Home</a><a href="/about/">About</a><a href="/contact/">Contact</a><a href="/app">Open the app</a></nav>
</div></header>
<main class="w">
<h1>{h1}</h1>
{body}
<p style="color:#57534e;font-size:14px;margin-top:32px">Last updated: <time datetime="{UPDATED}">{UPDATED_H}</time></p>
</main>
<footer><div class="w">
<nav aria-label="Footer"><a href="/about/">About BRUM</a><a href="/contact/">Contact us</a><a href="{LEGAL}/privacy">Privacy policy</a><a href="{LEGAL}/terms">Terms of service</a><a href="{LEGAL}/refund">Refund policy</a><a href="{PLAY}" rel="noopener">BRUM on Google Play</a></nav>
<p>© 2026 BRUM Delivery, Sri Lanka.</p>
</div></footer>
</body>
</html>
"""
CTA=f'<div class="cta"><a class="btn p" href="/app">Book a ride</a><a class="btn s" href="{PLAY}" rel="noopener">Get the Android app</a></div>'
home=f"""<p class="lead">BRUM is a Sri Lanka app for rides, deliveries from local shops, and local jobs. You can book a tuk, bike or car, order from shops near you, and find or post jobs, in one app on Android or the web.</p>
{CTA}
<h2>What you can do with BRUM</h2>
<div class="grid">
<div class="card"><h3>Book a ride</h3><p>Choose a bike, tuk or car, see the fare before you confirm, and track your driver live on the map.</p></div>
<div class="card"><h3>Order from local shops</h3><p>Browse nearby shops, pay cash on delivery or online, and follow your rider to your door.</p></div>
<div class="card"><h3>Find or post jobs</h3><p>Browse local job posts, save the ones you like and apply in the app. Employers can post jobs too.</p></div>
<div class="card"><h3>Food and grocery <span class="tag">Coming soon</span></h3><p>Restaurant food and grocery ordering are on the way.</p></div>
</div>
<h2>How booking a ride works</h2>
<ol><li>Open the app and set your pickup and drop-off.</li><li>Pick a vehicle and check the fare.</li><li>Confirm, and a nearby driver accepts.</li><li>Share your start PIN with the driver, ride, and pay in cash or online.</li></ol>
<h2>Drive or deliver with BRUM</h2>
<p>Drivers and delivery riders use the separate BRUM Driver app. <a href="https://play.google.com/store/apps/details?id=com.mnd.mnd_rider" rel="noopener">Get BRUM Driver on Google Play</a>.</p>
<h2>Questions</h2>
<p>Read <a href="/about/">more about BRUM</a> or <a href="/contact/">contact our support team</a>.</p>"""
about=f"""<p class="lead">BRUM Delivery is a Sri Lankan local services platform. One app lets customers book rides, order from local shops and find jobs, and a separate driver app connects them with local riders and drivers.</p>
<h2>What BRUM offers</h2>
<ul><li><strong>Rides:</strong> bike, tuk and car rides with an upfront fare and live tracking.</li><li><strong>Shop delivery:</strong> orders from local shops, paid cash on delivery or online through PayHere.</li><li><strong>Jobs:</strong> local job listings that anyone can browse and employers can post.</li><li><strong>Food and grocery:</strong> coming soon.</li></ul>
<h2>Who uses BRUM</h2>
<p>Customers use the BRUM app on Android or at <a href="/app">mnd.lk/app</a>. Shop owners manage orders in the BRUM shop app, and drivers and riders use BRUM Driver.</p>
<h2>Your data and payments</h2>
<p>How we handle your data is set out in our <a href="{LEGAL}/privacy">privacy policy</a>. Our <a href="{LEGAL}/terms">terms of service</a> and <a href="{LEGAL}/refund">refund policy</a> explain payments and refunds.</p>
{CTA}"""
contact=f"""<p class="lead">You can reach BRUM Delivery support by email or phone. For a problem with an order or a ride, you can also use support chat inside the app.</p>
<h2>Support</h2>
<ul><li>Email: <a href="mailto:masterndelivery111@gmail.com">masterndelivery111@gmail.com</a></li><li>Phone: <a href="tel:+94776376869">+94 77 637 6869</a></li><li>In the app: open <a href="/app">the BRUM app</a> and go to Support.</li></ul>
<h2>Drivers and shops</h2>
<p>Want to drive or deliver? Download <a href="https://play.google.com/store/apps/details?id=com.mnd.mnd_rider" rel="noopener">BRUM Driver on Google Play</a>. If you have a shop and want to sell on BRUM, email us with your shop name and location.</p>
<h2>Delete your account</h2>
<p>To delete a driver account, see <a href="{LEGAL}/rider-delete">how to delete a BRUM Driver account</a>.</p>"""
for path,args in {'/':("BRUM Delivery – Rides, Shop Delivery and Jobs in Sri Lanka","Book a tuk, bike or car, order from local shops, and find local jobs in one Sri Lanka app. On Android and the web.","Rides, shop delivery and jobs in one Sri Lanka app",home,"Home"),
 '/about/':("About BRUM Delivery – Sri Lanka Local Services App","BRUM Delivery is a Sri Lankan app for rides, local shop delivery and jobs, with a separate app for drivers and riders.","About BRUM Delivery",about,"About"),
 '/contact/':("Contact BRUM Delivery Support","Contact BRUM Delivery by email or phone, or use support chat in the app.","Contact BRUM Delivery",contact,"Contact")}.items():
    out=os.path.join(root,path.strip('/'),'index.html')
    open(out,'w',encoding='utf-8',newline='\n').write(page(path,*args))
