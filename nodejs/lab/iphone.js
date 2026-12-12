// Optional local music-only adapter. Never expose the control lab or its token on the LAN.
import tls from 'node:tls';
import {execFileSync} from 'node:child_process';
import {randomBytes,timingSafeEqual,X509Certificate} from 'node:crypto';
import {mkdir,readFile,writeFile} from 'node:fs/promises';
import {networkInterfaces} from 'node:os';
import {fileURLToPath} from 'node:url';
import {join} from 'node:path';
import {FrameDecoder,encodeProxy,decodeProxy,frame,ProxyType as T} from '../src/codec.js';
import {certificateFingerprint} from '../src/client.js';

const base='http://127.0.0.1:17818/api/';
const host=process.argv[2]??'127.0.0.1',port=17828;
if(!Object.values(networkInterfaces()).flat().some(x=>x.address===host) ||
    !/^(127\.0\.0\.1$|10\.|172\.(1[6-9]|2\d|3[01])\.|192\.168\.)/.test(host))throw Error('请指定本机的局域网 IPv4 地址');
const dir=fileURLToPath(new URL('../../captures/iphone/'+host+'/',import.meta.url));
await mkdir(dir,{recursive:true,mode:0o700});
const key=join(dir,'relay.key'),cert=join(dir,'relay.pem'),file=join(dir,'music.roadlyrics');
const secret=await readFile(join(dir,'secret'),'utf8').catch(async error=>{
  if(error.code!=='ENOENT')throw error;
  execFileSync('openssl',['req','-x509','-newkey','rsa:2048','-nodes','-subj','/CN=RoadLyrics','-days','365','-keyout',key,'-out',cert],{stdio:'ignore'});
  const value=randomBytes(32).toString('hex');
  await writeFile(join(dir,'secret'),value,{mode:0o600,flag:'wx'});
  return value;
});
const options={cert:await readFile(cert),key:await readFile(key),minVersion:'TLSv1.2',handshakeTimeout:6000};
const fingerprint=certificateFingerprint(new X509Certificate(options.cert).raw);
await writeFile(file,JSON.stringify({host,port,fingerprint,signature:secret,relay:true}),{mode:0o600});
let token;
async function api(path,body){
  if(!token)token=(await (await fetch(base+'bootstrap',{signal:AbortSignal.timeout(3000)})).json()).token;
  const response=await fetch(base+path,{method:body?'POST':'GET',headers:{'X-Lab-Token':token,'Content-Type':'application/json'},
    body:body?JSON.stringify(body):undefined,signal:AbortSignal.timeout(7000),redirect:'error'});
  if(response.status===403)token=null;
  if(!response.ok)throw Error('音乐服务未就绪');
  if(path.startsWith('music/cover?'))return Buffer.from(await response.arrayBuffer());
  return response.json();
}
const did='music-adapter';
const allowControls=process.argv.includes('--controls');
const server=tls.createServer(options,socket=>{
  const frames=new FrameDecoder(16384);
  let ok=false,ready=false,latest,previous='',cover='',rawLyrics=[],polling=false,timer;
  let busy=false,asked=0,lastControl=0;
  const send=m=>{if(!socket.destroyed)socket.write(frame(encodeProxy({version:20,...m})))};
  const report=(iid,...args)=>send({id:250,type:T.REPORT_SPEC,reportSpec:{spec:JSON.stringify({
    method:'event_occurred_v3',params:{did,iid,arguments:args.map(value=>({value}))}})}});
  function detail(){
    const m=latest,t=m?.track;if(!t)return;
    report('14.1.7',{id:t.id,name:t.name,author:t.author,totalTime:t.duration,playTime:m.position,
      playState:m.playState,playable:allowControls&&t.playable!==false,supportLyric:t.supportLyric});
  }
  function progress(){
    if(!latest?.track)return;
    const pos=latest.position+(latest.playState===1?Math.max(0,Date.now()-latest.positionAt):0);
    report('14.1.13',Math.min(latest.track.duration||Infinity,pos),latest.playState,latest.track.id);
  }
  function lyrics(){
    if(!latest?.track)return;
    const [normal,karaoke]=rawLyrics;
    report('14.1.17',normal||karaoke?0:-1,latest.track.id,normal||'',karaoke||'');
  }
  async function poll(){
    if(polling || socket.destroyed)return;
    polling=true;
    try{
      let m=await api('music');
      if(!m.connected){socket.destroy();return}
      if(!m.active && m.did && Date.now()-asked>12000){asked=Date.now();m=await api('music/start',{did:m.did})}
      if(!latest)send({type:T.NOTIFY_DEVICE_CHANGED,notifyDeviceChanged:{deviceJson:JSON.stringify({did,model:'micar.car.adapter',status:1})}});
      const changed=m.track?.id!==latest?.track?.id;
      latest=m;
      if(!m.track)return;
      if(changed){rawLyrics=[];cover='';detail()}
      const revision=JSON.stringify([m.track.id,m.lyricState,m.lyrics]);
      if(revision!==previous){
        const s=await api('state?after=2147483647');
        const args=s.events?.[m.did]?.['14.1.17']?.value;
        const regular=m.lyrics.map(l=>l.at===null?l.text:
          '['+Math.floor(l.at/60000)+':'+((l.at%60000)/1000).toFixed(3).padStart(6,'0')+']'+l.text).join('\n');
        rawLyrics=args?.[1]?.value===m.track.id&&args[0]?.value===0?[args[2]?.value||regular,args[3]?.value]:[regular,''];
        previous=revision;lyrics();
      }
      const revisionCover=m.track.id+'/'+m.coverRevision;
      if(m.coverState==='ready'&&cover!==revisionCover){cover=revisionCover;report('14.1.16',m.track.id)}
      progress();
    }catch{socket.destroy()}finally{polling=false}
  }
  async function handle(request){
    const id=request.id;
    if(!ok){
      const given=Buffer.from(request.auth?.signature??'');
      if(request.type!==T.AUTH||given.length!==secret.length||!timingSafeEqual(given,Buffer.from(secret))){socket.destroy();return}
      ok=true;socket.setTimeout(60000);send({id,type:T.AUTH,auth:{signature:'music-only'}});return;
    }
    if(request.type===T.HEART_BEAT){send({id,type:T.HEART_BEAT,heartBeat:{type:2}});return}
    if(request.type===T.SUB_DEV&&!ready){
      ready=true;send({id,type:T.SUB_DEV_RSP,subDevRsp:{status:0}});
      timer=setInterval(poll,800);await poll();return;
    }
    if(!ready||request.type!==T.PUBLISH_SPEC)return;
    const spec=JSON.parse(request.publishSpec.spec),p=spec.params;
    if(p?.did!==did)return;
    const result={code:200};
    if(spec.method==='action_v3'){
      const m=latest, t=m?.track;
      switch(p.iid){
        case '14.1.5':detail();break;
        case '14.1.6':progress();break;
        case '14.1.14':if(t?.id===p.in?.[0]?.value)lyrics();else result.code=-1;break;
        case '26.4.2':
          if(t&&m.coverState==='ready'){
            try{
              const data=await api('music/cover?'+new URLSearchParams({did:m.did,track:t.id}));
              if(latest?.track?.id===t.id&&data.length<=7500000)result.out=[{value:data.toString('hex')}];
            }catch{result.code=-1}
          }else result.code=-1;
          break;
        case '14.1.3':case '14.1.9':{
          const value=p.in?.[0]?.value;
          const operation=p.iid==='14.1.3'?'toggle':value===1?'previous':value===2?'next':null;
          if(!allowControls||!operation||!t||busy||Date.now()-lastControl<400){result.code=-1;break}
          busy=true;lastControl=Date.now();
          try{await api('music/control',{did:m.did,operation})}catch{result.code=-1}finally{busy=false}
          break;
        }
        default:result.code=-1;
      }
    }else if(!['subscribe_properties_v3','subscribe_events_v3'].includes(spec.method))result.code=-1;
    send({id,type:T.PUBLISH_SPEC_RSP,publishSpecRsp:{spec:JSON.stringify({id:spec.id,result})}});
  }
  socket.setTimeout(6500,()=>socket.destroy());
  socket.on('error',()=>{});socket.on('close',()=>clearInterval(timer));
  socket.on('data',chunk=>{
    try{for(const bytes of frames.push(chunk))handle(decodeProxy(bytes)).catch(()=>socket.destroy())}
    catch{socket.destroy()}
  });
});
server.maxConnections=3;
server.listen(port,host,()=>console.log('随行歌词 · '+(allowControls?'含音乐控制':'只读')+' · '+host+':'+port+'\n配对文件 '+file));
