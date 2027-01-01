// What Orca's sidebar adds to the board's page (panel/make puts this at the start of the page's script). The page shows one
// project's board; this adds the list of projects around it, and carries what the page reads and sends to the plugin's worker.
// Orca refuses a request with an undefined field in it, so those are left out here. What goes wrong is in `orca plugin logs`.
const worker=(name,input={})=>orca.plugin.request(name,JSON.parse(JSON.stringify(input))).catch(e=>{console.error(`${name}: ${e.code||''} ${e.message}`);throw e}),picturesOf={},BLANK='data:image/gif;base64,R0lGODlhAQABAAAAACH5BAEKAAEALAAAAAABAAEAAAICTAEAOw==';
// Orca closes this page whenever another sidebar tab is picked, so where you were, and words you were typing, are kept.
// The tab (a custom editor, so it has a document) is a page of its own beside the sidebar's, and has its own place.
const PAGE=orca.document?'tab':'bar',[KEPT,THEIRS]=PAGE=='tab'?['devTeamTab','devTeam']:['devTeam','devTeamTab'];if(orca.document)orca.document.get().catch(()=>{});
const saved=k=>{try{return JSON.parse(localStorage[k])}catch(e){return{}}},kept=saved(KEPT),keep=x=>{Object.assign(kept,x);try{localStorage[KEPT]=JSON.stringify(kept)}catch(e){}};
let onProject='',onMachine='',projectList={ready:false,projects:[]},writesTo='',otherFor=null;

let missed=0;
// One that doesn't arrive leaves the list as it was; after a second one it can't be trusted any more.
const listed=first=>worker('projects.get',{first:first&&PAGE}).then(x=>{missed=0;return projectList=x},e=>projectList=++missed<2&&projectList.ready?projectList:{ready:false,projects:[],stopped:e.message||'no reason given'});
// The first list says which board to show: the one you had open, or the only one there is.
const started=listed(true).then(({projects:p})=>{const back=inWindow()!=!!kept.out;if(back)handedBack();around();if(inWindow()){onProject='';return draw()}const was=p.find(x=>x.root==kept.root)||kept.root==null&&p.length==1&&p[0];if(was){onProject=was.root;onMachine=was.machine||'';cur=(kept.at||{})[onProject]}else draw()});

// --- the page's own requests, through the worker ---
const fetch=async(path,{body}={})=>{await started;const answer=({status,text})=>({ok:status==200,status,text:async()=>text,json:async()=>JSON.parse(text)});
 if(path=='/state'){if(!onProject)return answer({status:200,text:stamp});const root=onProject,r=await worker('board.state',{root}).catch(()=>{throw onMachine?`${onMachine} can’t be reached, so this page is out of date. It is asked again every few seconds.`:'The board has stopped, so this page is out of date. It is started again within a minute.'});
  if(r.status==404)throw'This board is switched off. To bring it back, ask the team for the board, or run board open in the project.';return answer(withPictures(r,root))}
 const{root=onProject,hold,...click}=JSON.parse(body);return answer(await worker(path=='/act'?'board.act':'board.show',{root,hold,click}))};
function withPictures({status,text},root){return{status,text:text.replace(/"\/pic\/q\d+\/\d+"/g,m=>{const k=root+m;
 if(picturesOf[k]==null){picturesOf[k]='';picture(root,JSON.parse(m)).then(u=>{picturesOf[k]=u;stamp='';if(root==onProject)load()},()=>delete picturesOf[k])}return JSON.stringify(picturesOf[k]||BLANK)})}}
async function picture(root,path){const parts=[];let type='',from=0,size=1;while(from<size){const p=await worker('board.picture',{root,path,from});({type,size}=p);const b=Uint8Array.from(atob(p.data),c=>c.charCodeAt(0));if(!b.length)break;parts.push(b);from+=b.length}return URL.createObjectURL(new Blob(parts,{type}))}
// The worker holds a press while it can still be undone, and sends it itself when this page is closed before that.
const tellPage=tell;tell=(label,b,undo)=>{const root=b.root||onProject||writesTo,here=onProject,hold=PAGE+':'+String(Math.random()).slice(2),click={...b},draft=b.ask?root+' '+b.ask:b.about?root+' about '+b.about:'';delete click.root;
 worker('board.hold',{root,hold,click}).catch(()=>{});if(draft)write(draft,'');
 tellPage(label,{...click,root,hold},()=>{worker('board.drop',{hold}).catch(()=>{});if(draft&&b.text)write(draft,b.text);if(b.kind=='message'&&!onProject)writeTo(root,nameOf(projectList.projects.find(p=>p.root==root)||{name:'the project'}));if(undo&&(b.root||here==onProject))undo()})};

// --- one project, and the list of them ---
async function openProject(root,to,then){if(T)await words();if(pending)pending();onProject=root;onMachine=(projectList.projects.find(p=>p.root==root)||{}).machine||'';keep({root});fresh++;
 S=T=row=last=open=null;asks=[];stamp='';box='';more=list=telling=false;part={};typed={};cur=(kept.at||{})[root];if(to){view=to;try{localStorage.boardView=to}catch(e){}}
 $('view').replaceChildren();$('down').className=document.body.className='';scrollTo(0,0);if(!root){draw();return listed().then(()=>onProject||draw())}
 await load(true);if(!S||root!=onProject)return;if(then)return then();const t=view=='test'&&S.tests.find(t=>t.status=='running');if(t)openTest(t)}
const drawPage=draw;draw=()=>onProject?drawProject():drawProjects();
// --- the boards in a window of their own ---
// The sidebar then only says so, and goes on from where the window was once that closes. Each keeps its place in the other's words.
const inWindow=()=>PAGE=='bar'&&!!projectList.own;
const POP='<path d="M56 16h28v28M84 16 46 54M72 58v26H16V28h26"/>',GLOBE='<circle cx="50" cy="50" r="37"/><path d="M13 50h74M50 13c-24 22-24 52 0 74M50 13c24 22 24 52 0 74"/>';
function popOut(){const l='Open in a tab';return PAGE=='bar'&&!inWindow()&&projectList.projects.some(p=>!p.machine)?el('button',{class:'turner popout',title:l,'aria-label':l,on:toTab},svg('chev',POP)):null}
function headerPop(){const s=document.querySelector('header .pops'),b=popOut();if(s&&!s.firstChild!=!b)s.replaceChildren(b||'')}
async function toTab(){const t=saved(THEIRS);try{localStorage[THEIRS]=JSON.stringify({...t,root:onProject,at:{...t.at,...kept.at},drafts:{...t.drafts,...kept.drafts},view,go:Date.now()})}catch(e){}await openBoards()}
async function openBoards(){const wrong=await worker('boards.open',{}).catch(()=>'The boards could not be opened. Try again in a moment.');if(wrong)toast(wrong)}
const handedBack=()=>{const out=inWindow();if(out)return keep({out});const t=saved(THEIRS);keep({out,root:t.root,at:{...kept.at,...t.at},drafts:{...kept.drafts,...t.drafts}})};
async function turned(){if(PAGE!='bar'||inWindow()==!!kept.out)return;handedBack();if(kept.out)return onProject&&openProject('');if(projectList.projects.some(p=>p.root==kept.root)){let v;try{v=localStorage.boardView}catch(e){}return openProject(kept.root,v)}}
// In the tab: the place the sidebar sends, and once, how to give the tab a window.
function arrived(){const x=saved(KEPT);if(!x.go||x.go==kept.told)return;Object.assign(kept,x);keep({told:x.go});if(!kept.tip&&!projectList.own){keep({tip:true});toast('For a window of its own, right-click this tab and choose Move to New Window.')}return x}

function drawProject(){if(!S)return;document.querySelector('header').hidden=false;document.querySelector('header b').replaceChildren(S.project,onMachine?el('span',{class:'at'},'on '+onMachine):'');document.querySelector('header .away').hidden=!!onMachine;headerPop();if(!$('dlg').open)$('dlg').querySelector('h2').textContent='Message the team';
 if(view=='ask'&&asks.length&&!box)box=['answer','about'].find(k=>(kept.drafts||{})[draftOf(asks[at()].id,k)])||'';
 drawPage();if(onMachine)thereOnly();if(view!='ask'||!cur)return;const typing=$('own'),draft=(kept.drafts||{})[draftOf(cur)];if(typing&&draft&&!typing.value){typing.value=draft;typing.oninput()}if((kept.at||{})[onProject]!=cur)keep({at:{...kept.at,[onProject]:cur}})}
// A file or a test app on that machine is at an address only its own browser can open.
const thereOnly=()=>{for(const a of document.querySelectorAll('#view a[href]'))if(/^(localhost|.+\.localhost|127\..+|\[::1\])$/.test(new URL(a.href).hostname))a.replaceWith(el('span',{class:'gone'},a.textContent,el('span',{class:'soft'},` (opens on ${onMachine})`)))};
const draftOf=(id,k=box)=>onProject+(k=='about'?' about ':' ')+id,write=(k,text)=>{const drafts={...kept.drafts};if(text.trim())drafts[k]=text;else delete drafts[k];keep({drafts})};
addEventListener('input',e=>{if(e.target.id=='own'&&onProject&&cur)write(draftOf(cur),e.target.value)});

const stateIn=(p,x)=>p.asks.some(a=>a.who==x.id)||p.waiting.includes(x.id)?'you':p.asks.some(a=>a.holds.includes(x.id))?'held':x.state,LOOKS={you:0,stuck:0,work:1,held:2,rest:3};
const faceIn=(p,x,s=stateIn(p,x))=>face(x.role,x.variant,{held:'rest',stuck:'you'}[s]||s);
function drawProjects(){const{projects,ready,stopped}=projectList,n=projects.reduce((n,p)=>n+p.asks.length,0),k=document.activeElement&&document.activeElement.dataset&&document.activeElement.dataset.k;
 document.querySelector('header').hidden=true;$('view').className='projects';
 $('view').replaceChildren(...(stopped?[el('h1',{},'The plugin isn’t answering.'),el('p',{class:'soft'},'It is asked again every few seconds. Orca says: '+stopped)]:!ready?[el('p',{class:'soft'},'Looking for your projects…')]:
  [...(!projects.length?[el('h1',{},'No Owner board on this machine.'),el('p',{class:'soft'},'Turn one on with /dev-team:board in a project, and it shows here.')]:[el('div',{class:'top'},el('h1',{},n?many(n,'question')+' for you.':'Nothing needs you.'),popOut()),...inWindow()?[el('p',{class:'soft'},'The boards are open in their own window.'),el('div',{class:'quick'},el('button',{class:'main','data-k':'window',on:openBoards},'Show the window'))]:together().map(projectRow)]),...inWindow()?[]:unreached()]));
 if(k){const b=document.querySelector(`[data-k="${CSS.escape(k)}"]`);if(b)b.focus({preventScroll:true})}}
// The same project on two machines is one row. Two copies on one machine stay two: each has its own board and nothing to tell them apart by.
function together(){const rows=new Map,taken=new Set;for(const p of projectList.projects){const one=p.repo+'@'+(p.machine||''),key=p.repo&&!taken.has(one)?p.repo:p.root;taken.add(one);rows.set(key,[...rows.get(key)||[],p])}
 const waits=r=>r.places.some(p=>p.asks.length)?0:1;return[...rows].map(([key,places])=>({key,name:places[0].name,places:places.sort((a,b)=>(a.machine||'').localeCompare(b.machine||''))})).sort((a,b)=>waits(a)-waits(b)||a.name.localeCompare(b.name))}
// Machines that are off: the ones that had a board say when they were last there.
function unreached(){const away=projectList.away||[],line=(names,more)=>el('p',{class:'soft s unreached'},names,' can’t be reached.'+more),never=away.filter(m=>!m.seen).map(m=>m.name);
 return[...away.filter(m=>m.seen).map(m=>line(m.name,` Last seen ${age(m.seen/1000)}, with ${m.asks?many(m.asks,'question'):'no questions'}.`)),...(never.length?[line(never.length>1?never.slice(0,-1).join(', ')+' and '+never.at(-1):never[0],'')]:[])]}
// The one you opened, or the only one with something to answer.
const unfolded=()=>{const r=together().filter(r=>r.places.some(p=>p.asks.length));return kept.unfolded??(r.length==1?r[0].key:'')};
// Each team stands on its own block: its pages, then the questions when the project is open. Only a project with questions opens.
function projectRow({key,name,places}){const on=unfolded()==key,several=places.length>1,title=[el('b',{},name)],
 doing=x=>{const w=x.people.filter(y=>stateIn(x,y)=='work').length;return x.problem||[x.asks.length?many(x.asks.length,'question'):'No questions',x.tries&&x.tries+' to try',w&&w+' working'].filter(Boolean).join(', ')},
 crew=x=>x.people.length>0&&el('span',{class:'crew'},x.people.slice().sort((a,b)=>LOOKS[stateIn(x,a)]-LOOKS[stateIn(x,b)]).map(y=>faceIn(x,y)));
 return el('section',{class:'project'},places.some(x=>x.asks.length)?el('button',{class:'title','data-k':key,'aria-expanded':on,on:()=>{keep({unfolded:on?'':key});otherFor=null;draw()}},title,svg('chev','<path d="M14 34l36 36 36-36"/>')):el('div',{class:'title'},title),
  places.map(x=>el('div',{class:'group'},el('div',{class:'head'},el('span',{class:'soft s'},(several||x.machine)&&[el('strong',{},x.machine||(/Mac/.test(navigator.platform)?'This Mac':'This computer')),' '],doing(x)),crew(x)),insideOf(x,on))))}
function insideOf(p,on){const goes=(to,l,n)=>el('button',{class:'link','data-k':to+p.root,on:()=>openProject(p.root,to)},l,n?` (${n})`:'');
 return(!p.problem||!p.machine)&&el('div',{class:'inside'},el('div',{class:'goes'},p.problem?el('button',{class:'link',on:()=>openBoard(p.root)},'Open the board in your browser'):[goes('ask','Focus',p.asks.length),goes('all','Dashboard'),goes('test','Testing',p.tries),goes('allow','Allowed'),el('span',{class:'tell'},el('button',{class:'link',on:()=>writeTo(p.root,nameOf(p))},'Message the team'),!p.machine&&away(()=>p.root))]),
   on&&p.asks.slice(0,3).map(a=>quickRow(p,a)),on&&p.asks.length>3&&el('button',{class:'fold s',on:()=>openProject(p.root,'ask')},`See all ${p.asks.length} questions`))}
const nameOf=p=>p.machine?`${p.name} on ${p.machine}`:p.name;
// The answer the team recommends is one press; the others are behind another. One you have to look at first opens the question.
function quickRow(p,a){const o=otherFor==p.root+a.id,see=(own)=>openProject(p.root,'ask',()=>{cur=a.id;own?openOwn():draw()}),who=p.people.find(x=>x.id==a.who)||{role:'orchestrator',name:'The team'},say=(b,l)=>{otherFor=null;tell(l,{...b,root:p.root,ask:a.id})},
  pick=i=>el('button',{class:i?'clip':'main clip',title:a.options[i].note,on:()=>say({kind:'answer',choice:i},a.options[i].label)},a.options[i].label),look=!a.recommend||a.pictures>1?a.steps?'Show me the steps':'Have a look':'';
 return el('div',{class:'q'},face(who.role,who.variant,'you'),el('button',{class:'ask-it','data-k':'q'+p.root+a.id,on:()=>see()},a.short),el('p',{class:'soft s'},a.gist||`${who.name} asked ${age(a.at)}.`),a.talk&&el('p',{class:'s'},saidLast(a.talk)),
  el('div',{class:'quick'},look?el('button',{class:'main',on:()=>see()},look):pick(0),!look&&el('button',{'data-k':'o'+p.root+a.id,'aria-expanded':o,'aria-label':'Other answers: '+a.short,on:()=>{otherFor=o?null:p.root+a.id;draw()}},'Other'),
   (o||look)&&[!look&&a.options.slice(1).map((_,i)=>pick(i+1)),!look&&el('button',{on:()=>see(true)},'In your own words'),el('button',{class:'link',on:()=>say({kind:'later'},'Not now')},'Not now')]))}
const away=root=>el('button',{class:'turner away',title:'Open the board in your browser','aria-label':'Open the board in your browser',on:()=>openBoard(root())},svg('chev',GLOBE));
async function openBoard(root){toast('Opening the board in your browser.');const wrong=await worker('board.browse',{root}).catch(()=>'The board could not be opened. Try again in a moment.');if(wrong)toast(wrong)}

// --- around the page: ready once the first list is here, when all of the page's script has run ---
function writeTo(root,name){writesTo=root;$('dlg').querySelector('h2').textContent=name?'Message the team of '+name:'Message the team';$('dlg').showModal();$('msg').focus()}
function around(){
 document.querySelector('header b').before(el('button',{class:'turner',title:'All projects','aria-label':'All projects',on:()=>openProject('')},svg('chev','<path d="M64 14 28 50l36 36"/>')));
 $('tell').after(away(()=>onProject),el('span',{class:'pops'}));
 $('tell').onclick=()=>writeTo('','');
 orca.plugin.on('projects.changed',x=>{projectList=x;turned();if(onProject)headerPop();else if(!$('dlg').open)draw()});
 if(PAGE=='tab'){setInterval(()=>worker('boards.here').catch(()=>{}),2000);addEventListener('storage',e=>{const x=e.key==KEPT&&arrived();if(x)openProject(x.root,x.view)});const x=arrived();if(x&&x.view)view=x.view}
 (function again(){setTimeout(()=>{if(!onProject&&!document.hidden)listed().then(()=>{turned();onProject||$('dlg').open||draw()});again()},projectList.ready&&!missed?30000:4000)})();
 // This page can't open anything by itself: links go to your browser, and a picture opens here.
 document.addEventListener('click',e=>{const a=e.target.closest('a[href]');if(!a)return;e.preventDefault();if(/^(blob|data):/.test(a.href))return bigger(a.href,a.querySelector('img').alt);orca.shell.openExternal(a.href).catch(()=>toast('Orca could not open that link.'))})}
function bigger(src,alt){const d=el('dialog',{class:'view-picture',on:()=>d.classList.contains('full')?d.close():d.classList.add('full')},el('img',{src,alt}));d.addEventListener('close',()=>d.remove());document.body.append(d);d.showModal()}
