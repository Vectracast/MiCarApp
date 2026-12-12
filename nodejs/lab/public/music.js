const $=id=>document.getElementById(id);
let token,basic,music,loading=false,commandBusy=false,sessionKey='',coverKey='',coverUrl,lyricKey='',listKey='',following=true,currentLine=-1;
const create=(tag,text,className)=>{const node=document.createElement(tag);if(text!==undefined)node.textContent=text;if(className)node.className=className;return node;};
const time=ms=>{const seconds=Math.max(0,Math.floor(ms/1000));return Math.floor(seconds/60)+':'+String(seconds%60).padStart(2,'0');};
function notice(text,error=false){$('notice').textContent=text;$('notice').classList.toggle('error',error);}
async function api(path,body){const r=await fetch('/api/'+path,{method:body===undefined?'GET':'POST',headers:{'X-Lab-Token':token??'',...(body===undefined?{}:{'Content-Type':'application/json'})},...(body===undefined?{}:{body:JSON.stringify(body)}),cache:'no-store'});const data=await r.json();if(!r.ok)throw new Error(data.error||'请求失败');return data;}
const sources={'local.protocol.demo':'本地模拟音源','com.netease.cloudmusic':'网易云音乐','com.tencent.qqmusic':'QQ音乐','com.tencent.qqmusiccar':'QQ音乐'};
// A session already running before the parser upgrade has only line times in
// /api/music. Reuse its last matching event without reconnecting the vehicle.
function restoreWordTimes(){
  const args=basic?.events?.[music?.did]?.['14.1.17']?.value;
  const raw=args?.[3]?.value;
  if(!music?.track||args?.[0]?.value!==0||args[1]?.value!==music.track.id||
    !raw||typeof raw!=='string'||!music.lyrics?.length||music.lyrics.some(l=>l.words))return;
  const rows=raw.slice(0,256000).split(/\r?\n/).filter(Boolean);
  if(rows.length!==music.lyrics.length)return;
  for(const [i,line] of music.lyrics.entries()){
    const row=rows[i],text=Array.from(line.text);
    if(line.at===null||!row.includes('['+line.text+']'))continue;
    const times=[...row.matchAll(/\((\d{1,8}),(\d{1,8}),(\d{1,8})\)/g)];
    if(!times.length||times.length!==text.length||Number(times[0][1])!==line.at)continue;
    line.words=times.map((tag,j)=>({text:text[j],at:Number(tag[1]),end:Number(tag[3])}));
  }
}
function controls(){
  const ready=music?.connected&&music.active&&music.track?.playable!==false&&Boolean(music.track)&&!commandBusy;
  for(const operation of ['previous','toggle','next'])$(operation).disabled=!ready||!music?.controls?.[operation];
  const playing=music?.playState===1;
  $('play-label').textContent=playing?'暂停':music?.playState===2?'播放':'播放/暂停';$('toggle').setAttribute('aria-label',$('play-label').textContent);
  const svg=$('play-icon');svg.replaceChildren();const path=document.createElementNS('http://www.w3.org/2000/svg','path');path.setAttribute('d',playing?'M7 5h3v14H7ZM15 5h3v14h-3Z':'m9 5 11 7-11 7Z');svg.append(path);
}
function render(){
  restoreWordTimes();
  const track=music?.track;
  $('connection').textContent=music?.connected?(basic?.mode==='demo'?'模拟车机已连接':'实车已连接'):'未连接车机';
  $('demo').hidden=basic?.connection==='ready';$('demo-notice').hidden=basic?.mode!=='demo';
  $('song-title').textContent=track?.name||'等待车机的音乐';$('artist').textContent=track?.author||'连接车辆后自动显示歌曲与歌手';
  $('source').textContent=track?(sources[track.source]||track.source||'车机当前音源'):'车机音源';
  $('play-state').textContent=!music?.connected?'连接已断开，当前信息可能已过期':music.playState===1?'车机正在播放':music.playState===2?'车机已暂停':'尚未取得播放状态';
  $('duration').textContent=time(track?.duration||0);controls();
  const lyrics=music?.lyrics??[],key=JSON.stringify([track?.id,lyrics,music?.lyricState]);
  if(key!==lyricKey){
    lyricKey=key;currentLine=-1;sweep=[];
    $('lyrics').replaceChildren(...lyrics.map(l=>create('li',l.text)));
    const timed=lyrics.some(l=>l.at!==null);$('lyric-scroll').classList.toggle('timed',timed);
    if(!timed)$('lyric-scroll').scrollTo({top:0,behavior:'instant'});
    $('lyric-empty').hidden=lyrics.length>0;
    $('lyric-empty').textContent=music?.lyricState==='loading'?'正在等待车机歌词…':track?'当前音源暂未提供歌词':'播放一首音乐，歌词会在这里出现。';
    $('lyric-note').textContent=timed?(lyrics.some(l=>l.words)?'逐字高亮 · 手动滚动可浏览歌词':'按每句时长估算高亮进度 · 手动滚动可浏览歌词'):'纯文本歌词可手动浏览';
  }
  const queue=music?.playlist??[],queueKey=JSON.stringify([track?.id,queue]);
  if(queueKey!==listKey){
    listKey=queueKey;$('playlist-count').textContent=queue.length?queue.length+'首':'等待车机上报';
    $('playlist').replaceChildren(...queue.map((item,index)=>{const li=create('li',undefined,item.id===track?.id?'current':'');const text=create('div');text.append(create('span',item.name||'未知歌曲','track-name'),create('span',item.author,'track-artist'));li.append(create('span',String(index+1).padStart(2,'0'),'index'),text,create('span',item.id===track?.id?'当前歌曲':'','playing-mark'));return li;}));
    if(!queue.length)$('playlist').append(create('li','车机尚未提供播放列表。','empty-list'));
  }
  renderCover();tick();
}
async function renderCover(){
  const key=JSON.stringify([basic?.connectionId,music?.did,music?.track?.id,music?.coverRevision,music?.coverState]);if(key===coverKey)return;coverKey=key;
  if(coverUrl){URL.revokeObjectURL(coverUrl);coverUrl=null;}$('cover').hidden=true;$('cover').removeAttribute('src');$('cover-placeholder').hidden=false;
  $('cover-message').textContent=music?.coverState==='loading'?'正在读取封面':music?.track?'当前音源暂无封面':'等待歌曲封面';
  if(music?.coverState!=='ready'||!music.track)return;
  try{
    const r=await fetch('/api/music/cover?'+new URLSearchParams({did:music.did,track:music.track.id}),{headers:{'X-Lab-Token':token},cache:'no-store'});
    if(!r.ok)throw new Error('封面尚不可用');const blob=await r.blob();if(coverKey!==key)return;
    coverUrl=URL.createObjectURL(blob);$('cover').src=coverUrl;$('cover').alt=music.track.name+' 的封面';$('cover').hidden=false;$('cover-placeholder').hidden=true;
  }catch{if(coverKey===key)$('cover-message').textContent='当前音源暂无封面';}
}
function centerLyric(instant=false){
  const line=$('lyrics').children[currentLine];if(!line||!following)return;
  const scroller=$('lyric-scroll'),box=scroller.getBoundingClientRect(),row=line.getBoundingClientRect();
  const top=scroller.scrollTop+row.top-box.top-scroller.clientTop+(row.height-scroller.clientHeight)/2;
  scroller.scrollTo({top:Math.max(0,top),behavior:instant||matchMedia('(prefers-reduced-motion: reduce)').matches?'instant':'smooth'});
}
const reducedMotion=matchMedia('(prefers-reduced-motion: reduce)');
let sweep=[],sweepFrame;
function playbackPosition(){
  const elapsed=music.connected&&music.playState===1?Math.max(0,Date.now()-music.positionAt):0;
  return Math.min(music.track?.duration||Infinity,(music.position||0)+elapsed);
}
function prepareSweep(line,lyrics,index){
  const lyric=lyrics[index],next=lyrics[index+1]?.at;
  // Without an end tag, avoid stretching the last syllable over a long outro.
  const fallback=lyric.at+Math.min(8000,Math.max(2500,Array.from(lyric.text).length*400));
  const end=lyric.end??next??Math.max(fallback,(lyric.words?.at(-1)?.at??lyric.at)+650);
  const parts=lyric.words?.length?lyric.words:[lyric];
  sweep=parts.map((part,i)=>{
    const node=create('span',part.text,'syllable');
    const until=Math.min(part.end??parts[i+1]?.at??end,parts[i+1]?.at??Infinity,next??Infinity,music.track?.duration||Infinity);
    return {node,at:part.at,end:until};
  });
  line.replaceChildren(...sweep.map(part=>part.node));
}
function paintLyric(position){
  const lines=music.lyrics??[];
  let lo=0,hi=lines.length;
  while(lo<hi){
    const mid=(lo+hi)>>>1;
    if(lines[mid].at!==null&&lines[mid].at<=position)lo=mid+1;else hi=mid;
  }
  const active=lo-1;
  if(active!==currentLine){
    const previous=$('lyrics').children[currentLine];
    if(previous){previous.classList.remove('current');previous.removeAttribute('aria-current');previous.textContent=lines[currentLine].text;}
    currentLine=active;sweep=[];
    const line=$('lyrics').children[active];
    if(line){line.classList.add('current');line.setAttribute('aria-current','true');prepareSweep(line,lines,active);}
    centerLyric();
  }
  for(const part of sweep){
    const progress=Math.min(1,Math.max(0,(position-part.at)/Math.max(1,part.end-part.at)));
    if(progress===part.progress)continue;
    part.progress=progress;
    part.node.style.setProperty('--sung',(progress*100).toFixed(2)+'%');
  }
}
function tick(){
  if(!music)return;
  const duration=music.track?.duration||0,position=playbackPosition();
  $('position').max=Math.max(duration,1);$('position').value=Math.min(position,duration);$('elapsed').textContent=time(position);
  cancelAnimationFrame(sweepFrame);
  paintLyric(position);
  if(music.connected&&music.playState===1&&music.lyrics?.length&&!reducedMotion.matches){
    const frame=()=>{
      const now=playbackPosition();
      paintLyric(now);
      if(!duration||now<duration)sweepFrame=requestAnimationFrame(frame);
    };
    sweepFrame=requestAnimationFrame(frame);
  }
}
reducedMotion.addEventListener('change',tick);
function setFollowing(value){
  following=value;$('follow').setAttribute('aria-pressed',String(value));$('follow').textContent=value?'跟随中':'恢复跟随';
  if(value)centerLyric();
}
$('follow').addEventListener('click',()=>setFollowing(!following));
$('lyric-scroll').addEventListener('wheel',event=>{if(!event.ctrlKey)setFollowing(false);},{passive:true});
$('lyric-scroll').addEventListener('keydown',event=>{if(['ArrowUp','ArrowDown','PageUp','PageDown','Home','End',' '].includes(event.key))setFollowing(false);});
$('lyric-scroll').addEventListener('touchmove',()=>setFollowing(false),{passive:true});
let resizeFrame;
new ResizeObserver(()=>{cancelAnimationFrame(resizeFrame);resizeFrame=requestAnimationFrame(()=>centerLyric(true));}).observe($('lyric-scroll'));
for(const operation of ['previous','toggle','next'])$(operation).addEventListener('click',async()=>{
  if(commandBusy||$(operation).disabled)return;commandBusy=true;controls();
  try{const result=await api('music/control',{did:music.did,operation});music=result.state;render();notice('音乐命令已获车端确认，播放状态以车机上报为准。');}
  catch(error){notice(error.message,true);}finally{commandBusy=false;controls();}
});
async function start(did){notice('正在同步当前歌曲、封面和歌词…');music=await api('music/start',{did});render();notice(music.errors?.length?'已建立音乐同步；部分信息暂不可用，可稍后刷新。':'已接入车机音乐。播放控制会直接作用于车辆音响。');}
async function poll(){
  if(loading||!token)return;loading=true;
  try{
    basic=await api('state');const car=basic.devices.find(d=>d.deviceType==='carDevice'&&d.status===1),key=basic.connectionId+'/'+car?.did;
    music=await api('music'+(car?'?did='+encodeURIComponent(car.did):''));render();
    if(basic.connection==='ready'&&car&&basic.ddfs[car.did]&&key!==sessionKey){sessionKey=key;await start(car.did);}
    else if(basic.connection!=='ready')notice('尚未连接车机。请在“连接与协议”中连接车辆，或体验本地模拟播放器。');
  }catch(error){notice(error.message+'。服务重启后请刷新页面。',true);}finally{loading=false;}
}
$('refresh').addEventListener('click',async()=>{
  if(loading)return;loading=true;$('refresh').disabled=true;
  try{const car=basic?.devices.find(d=>d.deviceType==='carDevice'&&d.status===1);if(!car||basic.connection!=='ready')throw new Error('请先连接车机或启动模拟播放器');await start(car.did);}
  catch(error){notice(error.message,true);}finally{loading=false;$('refresh').disabled=false;}
});
$('demo').addEventListener('click',async()=>{
  if(loading)return;loading=true;$('demo').disabled=true;notice('正在启动本地音乐演示…');
  try{await api('connect',{mode:'demo',musicDemo:true});sessionKey='';}
  catch(error){notice(error.message,true);}finally{loading=false;$('demo').disabled=false;await poll();}
});
$('cover').addEventListener('error',()=>{$('cover').hidden=true;$('cover-placeholder').hidden=false;$('cover-message').textContent='封面暂时无法显示';});
const bootstrap=await api('bootstrap');token=bootstrap.token;basic=bootstrap.state;await poll();setInterval(poll,1000);setInterval(tick,250);
