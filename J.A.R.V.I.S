<!DOCTYPE html>
<html lang="uz"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>Jarvis</title>
<style>
:root{--bg:#f4f7fb;--fg:#12202f;--card:#fff;--ac:#1e88e5;--mut:#6b7c8f;box-sizing:border-box;padding-top:env(safe-area-inset-top,0px);padding-bottom:env(safe-area-inset-bottom,0px)}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#0b1220;--fg:#e6f0ff;--card:#141e33;--ac:#4fc3f7;--mut:#8da2bd}}
:root[data-theme="dark"]{--bg:#0b1220;--fg:#e6f0ff;--card:#141e33;--ac:#4fc3f7;--mut:#8da2bd}
html,body{margin:0;min-height:100%;background:var(--bg);color:var(--fg);font-family:system-ui,sans-serif}
main{max-width:560px;margin:0 auto;padding:20px 16px;display:flex;flex-direction:column;align-items:center;gap:14px}
h1{margin:6px 0 0;letter-spacing:.3em;font-size:26px}
#orb{width:130px;height:130px;border-radius:50%;background:radial-gradient(circle at 35% 30%,#fff8,var(--ac));box-shadow:0 0 30px var(--ac);cursor:pointer;opacity:.5;transition:.3s}
#orb.on{opacity:1;animation:p 1.6s infinite}
@keyframes p{50%{transform:scale(1.08);box-shadow:0 0 60px var(--ac)}}
#st{color:var(--mut);font-size:14px;text-align:center;min-height:20px}
.row{display:flex;gap:10px;flex-wrap:wrap;justify-content:center;align-items:center;font-size:14px}
select,button{background:var(--card);color:var(--fg);border:1px solid var(--mut);border-radius:8px;padding:6px 10px;font-size:14px}
button{cursor:pointer}
#log{width:100%;background:var(--card);border-radius:12px;padding:10px 14px;min-height:120px;max-height:40vh;overflow-y:auto;box-sizing:border-box;font-size:14px}
#log p{margin:6px 0}.u{color:var(--mut)}.j{color:var(--ac)}
a.lk{display:inline-block;margin:4px 0;color:#fff;background:var(--ac);padding:5px 10px;border-radius:8px;text-decoration:none}
small{color:var(--mut);text-align:center;line-height:1.5}
</style></head><body><main>
<h1>JARVIS</h1>
<div id="orb" title="Yoqish / o’chirish"></div>
<div id="st">Boshlash uchun doirani bosing</div>
<div class="row">
<select id="lang"><option value="uz-UZ">O’zbek</option><option value="en-US">English</option><option value="ru-RU">Русский</option></select>
<label><input type="checkbox" id="wake" checked> “Jarvis” desam ishlasin</label>
</div>
<div id="log"></div>
<small>Masalan: “Jarvis, soat nechi”, “Jarvis, youtube musiqa”, “Jarvis, google ob-havo”, “Jarvis, och telegram”, “Jarvis, stop”.<br>English: “Jarvis, what time is it”, “open github”. Русский: “Джарвис, который час”, “открой ютуб”.</small>
</main>
<script>
const SR=window.SpeechRecognition||window.webkitSpeechRecognition;
const $=id=>document.getElementById(id),orb=$('orb'),st=$('st'),log=$('log');
let rec=null,on=false,speaking=false,ignoreUntil=0,running=false,tm=null,hIdx=-1,rdelay=300;
let VC=[];const loadV=()=>{VC=speechSynthesis.getVoices();fillV()};try{loadV();speechSynthesis.onvoiceschanged=loadV}catch(e){}
function fillV(){const s=$('vsel');if(!s)return;const l=$('lang').value.slice(0,2),cur=s.value;s.innerHTML='<option value="">Avto ovoz</option>';[...VC].sort((a,b)=>(b.lang.toLowerCase().startsWith(l)-a.lang.toLowerCase().startsWith(l))||a.name.localeCompare(b.name)).forEach(v=>{const o=document.createElement('option');o.value=v.name;o.textContent=v.name+' ('+v.lang+')';s.appendChild(o)});try{s.value=cur||localStorage.getItem('jv')||''}catch(e){}}
function pickVoice(l){const sv=$('vsel')&&$('vsel').value;if(sv){const f=VC.find(v=>v.name===sv);if(f)return f}const p=l.slice(0,2);let c=VC.filter(v=>v.lang.toLowerCase().startsWith(p));if(!c.length&&p==='uz')c=VC.filter(v=>v.lang.toLowerCase().startsWith('ru'));if(!c.length)return null;const pr=[/natural|neural|online/i,/google/i,/aria|jenny|female|svetlana|madina|katya|zira|milena|irina/i];for(const re of pr){const f=c.find(v=>re.test(v.name));if(f)return f}return c[0]}
const T={
'uz-UZ':{hi:'Salom, men Jarvisman. Eshitaman.',time:t=>'Soat '+t,date:d=>'Bugun '+d,open:'Ochyapman',nf:'Tushunmadim, qaytaring.',stop:'Yaxshi, to’xtadim.'},
'en-US':{hi:'Hello, I am Jarvis. I am listening.',time:t=>'It is '+t,date:d=>'Today is '+d,open:'Opening',nf:'Sorry, I did not get that.',stop:'Okay, stopping.'},
'ru-RU':{hi:'Привет, я Джарвис. Слушаю.',time:t=>'Сейчас '+t,date:d=>'Сегодня '+d,open:'Открываю',nf:'Не понял, повторите.',stop:'Хорошо, останавливаюсь.'}};
const SITES={telegram:'https://web.telegram.org',instagram:'https://instagram.com',gmail:'https://mail.google.com',github:'https://github.com',maps:'https://maps.google.com',facebook:'https://facebook.com',youtube:'https://youtube.com',телеграм:'https://web.telegram.org',инстаграм:'https://instagram.com',ютуб:'https://youtube.com',гитхаб:'https://github.com',почта:'https://mail.google.com'};
const add=(c,t,h)=>{const p=document.createElement('p');p.className=c;p.innerHTML=h||'';if(!h)p.textContent=t;log.appendChild(p);log.scrollTop=log.scrollHeight;return p};
function say(t){add('j','Jarvis: '+t);
  if(!window.speechSynthesis){if(on)start();return}
  speechSynthesis.cancel();const u=new SpeechSynthesisUtterance(t);u.lang=$('lang').value;u.rate=.95;u.pitch=1.05;u.volume=.9;const vv=pickVoice(u.lang);if(vv){u.voice=vv;u.lang=vv.lang}
  speaking=true;
  const done=()=>{speaking=false;ignoreUntil=Date.now()+700;if(on&&!running)setTimeout(start,100)};u.onend=done;u.onerror=done;setTimeout(()=>speechSynthesis.speak(u),40)}
function go(url){const p=add('j','','<a class="lk" target="_blank" rel="noopener" href="'+url+'">'+url.replace(/^https?:\/\//,'')+'</a>');
  try{window.open(url,'_blank')}catch(e){}}
function handle(raw){
  if(speaking||Date.now()<ignoreUntil)return;
  let s=raw.toLowerCase().trim();const t=T[$('lang').value];
  const wk=/(jarvis|джарвис|жарвис|жарвиз|ярвис)/;
  if($('wake').checked){if(!wk.test(s))return;}
  s=s.replace(wk,'').replace(/^[\s,.]+/,'');
  add('u','Siz: '+raw);
  let m;
  if(!s||(/^(salom|hello|hi|привет)/.test(s)&&s.length<12)){say(t.hi);return}
  if(/(stop|to’xta|to'xta|toxta|стоп|хватит|jim)/.test(s)){say(t.stop);on=false;ui();try{rec.abort()}catch(e){}return}
  if(/(time|soat|vaqt|время|час)/.test(s)){say(t.time(new Date().toLocaleTimeString($('lang').value,{hour:'2-digit',minute:'2-digit'})));return}
  if(/(date|today|sana|bugun|дата|сегодня|число)/.test(s)){say(t.date(new Date().toLocaleDateString($('lang').value,{weekday:'long',day:'numeric',month:'long'})));return}
  if(m=s.match(/(?:youtube|ютуб|ютьюб)\s+(.+)/)){say(t.open+' YouTube');go('https://www.youtube.com/results?search_query='+encodeURIComponent(m[1]));return}
  if(m=s.match(/(?:google|гугл|qidir|search|найди|поиск|izla)\s+(.+)/)){say(t.open+' Google');go('https://www.google.com/search?q='+encodeURIComponent(m[1]));return}
  if(m=s.match(/(?:open|och|ochib ber|открой|открыть)\s+(.+)/)){const n=m[1].trim();const u=SITES[n]||'https://www.google.com/search?q='+encodeURIComponent(n);say(t.open+' '+n);go(u);return}
  if(SITES[s]){say(t.open+' '+s);go(SITES[s]);return}
  say(t.nf)}
function ui(){orb.classList.toggle('on',on);st.textContent=on?'Eshityapman… ('+$('lang').value+')':'To’xtadi. Doirani bosing'}
function start(){
  if(!SR){st.textContent='Bu brauzer ovoz tanishni qo’llamaydi. Chrome yoki Edge ishlating.';return}
  if(speaking||running)return;hIdx=-1;
  rec=new SR();rec.lang=$('lang').value;rec.continuous=true;rec.interimResults=true;
  rec.onresult=e=>{rdelay=300;for(let i=e.resultIndex;i<e.results.length;i++){const r=e.results[i],x=r[0].transcript;clearTimeout(tm);if(r.isFinal){if(hIdx===i){hIdx=-1}else handle(x)}else{tm=setTimeout(()=>{if(hIdx!==i&&x.toLowerCase().replace(/(jarvis|джарвис|жарвис)/,'').trim().length>1){hIdx=i;handle(x)}},550)}}};rec.onstart=()=>{running=true};
  rec.onerror=e=>{if(e.error==='no-speech')rdelay=Math.min(2500,rdelay*2);if(e.error==='not-allowed'||e.error==='service-not-allowed'){on=false;ui();st.textContent=window.self!==window.top?'Bu oynada mikrofon bloklangan. Sahifani fayl qilib yuklab Chrome’da oching.':'Mikrofon ruxsati yo’q. Manzil satridagi qulf belgisi → Mikrofon → Ruxsat berish.'}};
  rec.onend=()=>{running=false;if(on&&!speaking)setTimeout(start,rdelay)};
  try{rec.start()}catch(e){}}
async function toggle(){
  if(on){on=false;ui();try{rec.abort()}catch(e){}return}
  try{const s=await navigator.mediaDevices.getUserMedia({audio:true});s.getTracks().forEach(t=>t.stop())}
  catch(e){const n=e&&e.name;on=false;ui();
    st.textContent=n==='NotFoundError'?'Mikrofon topilmadi. Mikrofonni ulang va Windows sozlamalarida yoqing.':(window.self!==window.top?'Bu oynada mikrofon bloklangan (Claude ichida). Sahifani fayl qilib yuklab Chrome’da oching yoki GitHub Pages’ga qo’ying.':'Mikrofon ruxsati berilmagan. Manzil satridagi qulf → Mikrofon → Ruxsat berish, so’ng sahifani yangilang.');return}
  on=true;ui();say(T[$('lang').value].hi)}
orb.onclick=toggle;
$('lang').onchange=()=>{fillV();if(on){try{rec.abort()}catch(e){}setTimeout(start,300)}};
// avtomatik boshlash: ruxsat oldin berilgan bo’lsa, sahifa ochilishi bilan eshitadi
if(navigator.permissions&&navigator.permissions.query){navigator.permissions.query({name:'microphone'}).then(p=>{if(p.state==='granted'){on=true;ui();start()}}).catch(()=>{})}
</script></body></html>
