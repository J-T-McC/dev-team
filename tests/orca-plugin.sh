#!/bin/bash
# Tests for the Orca plugin's panel (orca-plugin/panel): it is made from the board's page as it is now, and works in headless Chrome
# with a stand-in for Orca (skipped when no Chrome is found). The worker's own tests need Orca: `orca plugin test orca-plugin`.
# Run: tests/orca-plugin.sh
cd "$(dirname "$0")/.." || exit 1
. tests/board-helpers.bash
OUT=$(orca-plugin/panel/make --check 2>&1); RC=$?
ok "the panel is made from the board's page as it is now (orca-plugin/panel/make)" '[ $RC = 0 ]'
OUT=$(python3 -c 'import json;c=json.load(open("orca-plugin/orca-plugin.json"))["contributes"];print({p["entry"] for p in c["panels"]}&{e["entry"] for e in c["customEditors"]})')
ok "the tab has a page file of its own (Orca takes a file that both use for the tab, in the sidebar too)" '[ "$OUT" = "set()" ]'

CH=${CHROME:-}
for c in google-chrome google-chrome-stable chromium chromium-browser "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
         "$HOME"/Library/Caches/ms-playwright/chromium-*/chrome-mac*/"Google Chrome for Testing.app"/Contents/MacOS/"Google Chrome for Testing"; do
  [ -z "$CH" ] && command -v "$c" >/dev/null 2>&1 && CH=$c
done
if [ -z "$CH" ]; then echo "skip the panel in a browser: no Chrome found (set CHROME=<path>)"; else
  export FAKE_ORCA_DIR="$T/acme/.orca"
  python3 tests/board-project.py "$T/acme" && cd "$T/acme" && "$BOARD" up --hook >/dev/null && "$BOARD" json > "$T/state.json"
  python3 - "$REPO/orca-plugin/panel/index.html" "$T" <<'PY'
import json, sys
page, t = open(sys.argv[1]).read(), sys.argv[2]
s = json.load(open(t + "/state.json"))
two = [{"root": "/" + n, "name": n, "tries": 2, "waiting": [], "people": s["people"] if n == "acme" else [],
        "asks": [{**{k: a[k] for k in ("id", "short", "gist", "at", "who", "holds", "options")}, "recommend": a["recommend"], "steps": len(a["steps"]),
                  "pictures": len(a["pictures"])} for a in s["asks"]] if n == "acme" else []} for n in ("acme", "bakery")]
two += [{**two[0], "root": "studio:/acme", "machine": "studio"}]
for p in two: p["repo"] = "example.com/" + p["name"]
stub = """<script>
const said=[],asked=[],STATE=%s,LIST=%s;addEventListener('error',e=>said.push('error: '+e.message));console.error=(...a)=>said.push('error: '+a.join(' '));addEventListener('unhandledrejection',e=>said.push('error: '+e.reason));
const json=x=>x===null||/^(string|number|boolean)$/.test(typeof x)||typeof x=='object'&&Object.values(x).every(json); // Orca refuses anything else
let OWN={},posted;
window.orca={plugin:{on(e,f){posted=f},request:async(n,x)=>{if(!json(x))throw Object.assign(new Error('input: Invalid input'),{code:'invalid_params'});asked.push([n,x]);return n=='projects.get'?{ready:true,projects:LIST,away:[{name:'attic',asks:0}],...OWN}:n=='board.state'?{status:200,text:JSON.stringify(STATE)}:n=='board.act'?{status:200,text:'{"ok":true,"how":"chat"}'}:n=='boards.open'?'':n=='board.picture'?{type:'image/svg+xml',size:0,data:''}:null}},shell:{openExternal:async u=>said.push('link '+u)}};
const media=matchMedia;window.matchMedia=q=>/reduced-motion/.test(q)?{matches:false}:media(q); // the faces keep still on a computer set to reduce motion
let blinks=0,glances=0;new MutationObserver(l=>l.forEach(({target:t,attributeName:a})=>a=='class'?blinks+=t.classList.contains('blink'):glances+=t.matches('.pup')&&!!t.style.transform)).observe(document,{subtree:true,attributeFilter:['class','style']});
const wait=n=>new Promise(r=>setTimeout(r,n)),$$=q=>[...document.querySelectorAll(q)],press=(q,t)=>$$(q).find(b=>b.textContent.includes(t)).click();
setTimeout(async()=>{try{
 said.push('list '+document.querySelector('h1').textContent+' '+$$('.project .title b').map(b=>b.textContent)+' / '+$$('.project .head strong').map(b=>b.textContent)+' / '+document.querySelector('.unreached').textContent);
 press('.project .main','90 days');await wait(6000);said.push('sent '+JSON.stringify(asked.filter(a=>/hold|act/.test(a[0])).map(([n,x])=>[n,x.root,x.click])));
 press('.goes .link','Focus');await wait(200);said.push('focus '+document.querySelector('header b').textContent+' '+document.querySelector('.left h1').textContent);
 $$('.reads a')[0].click();
 const title=()=>document.querySelector('.left h1').textContent,was=title(),clicks=()=>JSON.stringify(asked.filter(a=>/hold|act/.test(a[0])).map(([n,x])=>n+' '+x.click.kind+' '+x.click.about+' '+x.click.text).slice(-2));
 press('.right .foot button','Ask the team about this');document.querySelector('#own').value='Why 90?';document.querySelector('#own').oninput();document.querySelector('#own').dispatchEvent(new Event('input',{bubbles:true}));const kept=Object.keys(JSON.parse(localStorage.devTeam).drafts);
 press('.right .foot button','Answer in your own words');const empty=!document.querySelector('#own').value;press('.right .foot button','Ask the team about this');press('.own .do','Ask the team');await wait(200);said.push('asked '+kept+' '+empty+' '+(title()==was)+' '+$$('.talk div').map(d=>d.textContent)+' '+Object.keys(JSON.parse(localStorage.devTeam).drafts).length+' '+$$('#own').length);
 STATE.asks.find(a=>a.question==was).talk=[{by:'you',text:'Why 90?',at:1},{by:'team',text:'The oldest request.',at:2}];await wait(6000);said.push('about '+clicks()+' '+$$('.talk div').map(d=>d.textContent));
 for(const[t,q]of[['Dashboard','.team button'],['Testing','.item'],['Allowed','.pick button']]){press('nav button',t);await wait(100);said.push(t+' '+$$(q).length)}
 press('nav button','Testing');await wait(100);press('.item .do','Start');await wait(100);press('.right .do','ready');await wait(200);press('nav button','Dashboard');await wait(100);
 $$('.row>button')[0].click();press('.more button','Do this next');await wait(6000);said.push('clicks '+asked.filter(a=>a[0]=='board.act').map(a=>a[1].click.kind));
 document.querySelector('[title="All projects"]').click();await wait(200);said.push('back '+$$('.project').length+' '+document.querySelector('header').hidden);
 const far=$$('.goes')[1];if(!far)press('.project .main','acme');await wait(100);[...$$('.goes')[1].querySelectorAll('.link')][0].click();await wait(200);
 said.push('far '+document.querySelector('header b').textContent+' '+getComputedStyle(document.querySelector('header .away')).display+' '+document.querySelector('.reads').textContent);
 press('.ans button','90 days');await wait(6000);said.push('far sent '+asked.filter(a=>a[0]=='board.act').pop()[1].root);
 document.querySelector('[title="All projects"]').click();await wait(200);
 const n=asked.filter(a=>a[0]=='projects.get').length;await wait(65000);said.push('later '+$$('.project').length+' '+(asked.filter(a=>a[0]=='projects.get').length-n));
 said.push('alive '+(blinks>2&&glances>2&&blinks+glances<60)+' '+[blinks,glances]);
 const out=()=>document.querySelector('.top .popout'),own=async open=>{OWN=open?{own:true}:{};posted({ready:true,projects:LIST,away:[],...OWN});await wait(300)};
 said.push('pop '+out().title);out().click();await wait(100);said.push(asked.at(-1)[0]+' '+!!JSON.parse(localStorage.devTeamTab).go);
 await own(true);said.push('own '+$$('.project').length+' '+$$('#view button').map(b=>b.textContent)+' '+!out());
 localStorage.devTeamTab=JSON.stringify({root:'/bakery'});await own(false);said.push('closed '+asked.filter(a=>a[0]=='board.state').pop()[1].root+' '+document.querySelector('header .popout').title);
}catch(e){said.push('error: '+e.stack)}document.body.innerHTML='<pre></pre>';document.querySelector('pre').textContent=said.join('\\n')},500);
</script>""" % (json.dumps(s).replace("<", "\\u003c"), json.dumps(two).replace("<", "\\u003c"))
open(t + "/panel.html", "w").write(page.replace("<script>", stub + "<script>", 1))
PY
  OUT=$("$CH" --headless --disable-gpu --no-sandbox --user-data-dir="$T/chrome" --virtual-time-budget=110000 --dump-dom "file://$T/panel.html" 2>/dev/null | sed 's/&amp;/\&/g')
  ok "no error in the page" '[[ $OUT == *"list "* && $OUT != *"error: "* ]]'
  ok "the list has every project, and the only one with questions is open" '[[ $OUT == *"list 8 questions for you. acme,bakery"* ]]'
  ok "a quick answer is held, then sent to its project" '[[ $OUT == *"[\"board.hold\",\"/acme\",{\"kind\":\"answer\",\"choice\":0,"*"[\"board.act\",\"/acme\",{\"kind\":\"answer\",\"choice\":0,"* ]]'
  ok "a project's name opens its Focus page" '[[ $OUT == *"focus acme How long should we keep a deleted invoice?"* ]]'
  ok "a link goes to the browser" '[[ $OUT == *"link http://localhost:"* ]]'
  ok "the board's other pages are there" '[[ $OUT == *"Dashboard "[1-9]* && $OUT == *"Testing 2"* && $OUT == *"Allowed 7"* ]]'
  ok "asking about a question: kept while you type, apart from an answer, and the question stays" '[[ $OUT == *"asked /acme about q1 true true YouWhy 90?,The teamNo reply yet. You sent this just now. 0 0"* ]]'
  ok "it is held, then sent with the question's id, and the reply shows" '[[ $OUT == *"about [\"board.hold about q1 Why 90?\",\"board.act about q1 Why 90?\"] YouWhy 90?,The teamThe oldest request."* ]]'
  ok "starting a test and changing the order of work are sent" '[[ $OUT == *"clicks answer,about,start,message"* ]]'
  ok "and back to the list" '[[ $OUT == *"back 2 true"* ]]'
  HERE="This computer"; [ "$(uname)" = Darwin ] && HERE="This Mac"
  ok "a project on two machines is one row with a line for each, and a machine that is off is named" '[[ $OUT == *"list"*" / $HERE,studio / attic can"*"t be reached."* ]]'
  ok "the other machine's page says so, has no browser button, and says what only opens there" '[[ $OUT == *"far acmeon studio none "*"(opens on studio)"* ]]'
  ok "and an answer on it goes to that machine" '[[ $OUT == *"far sent studio:/acme"* ]]'
  ok "somebody blinks or looks around now and then" '[[ $OUT == *"alive true"* ]]'
  ok "the list opens in a tab, which is told where you were" '[[ $OUT == *"pop Open in a tab"*"boards.open true"* ]]'
  ok "while the boards have their own window, the sidebar only has a button that shows it" '[[ $OUT == *"own 0 Show the window true"* ]]'
  ok "when the window closes, the sidebar goes on from there, and can open it again" '[[ $OUT == *"closed /bakery Open in a tab"* ]]'
  ok "the list is still there, and was read again, a minute later" '[[ $OUT == *"later 2 "[1-3]* ]]'
fi
exit $fail
