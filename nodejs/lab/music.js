import { parseLrc, parseLyrics } from './lyrics.js';
export { parseLrc };
import { spec } from '../src/spec.js';
import { LabError, text } from './validation.js';

export const MUSIC = { status:'14.1.2', toggle:'14.1.3', listQuery:'14.1.4', detailQuery:'14.1.5', progressQuery:'14.1.6',
  detail:'14.1.7', list:'14.1.8', switch:'14.1.9', progress:'14.1.13', lyricQuery:'14.1.14', cover:'14.1.16', lyric:'14.1.17', coverQuery:'26.4.2' };
const parse = value => { if(typeof value==='string' && /^[\s]*[\[{]/.test(value)) { try{return JSON.parse(value);}catch{} } return value; };
const values = args => (Array.isArray(args)?args:[]).map(arg=>parse(arg?.value));
const milliseconds = value => { const n=Number(value); return Number.isFinite(n)?Math.max(0,Math.min(n,86400000)):0; };
const string = value => typeof value==='string'?value.slice(0,1000):'';
export function imageBytes(input) {
  let bytes;
  if(Buffer.isBuffer(input)||input instanceof Uint8Array)bytes=Buffer.from(input);
  else if(typeof input==='string') {
    const value=input.replace(/^data:image\/(?:png|jpeg|webp);base64,/,'').replace(/\s/g,'');
    if(value.length>16*1024*1024)throw new Error('封面数据过大');
    bytes=Buffer.from(value,/^(?:[\da-f]{2})+$/i.test(value)?'hex':'base64');
  } else throw new Error('封面不是有效图片数据');
  if(!bytes.length||bytes.length>8*1024*1024)throw new Error('封面图片为空或过大');
  const type=bytes.subarray(0,8).equals(Buffer.from([137,80,78,71,13,10,26,10]))?'image/png':bytes[0]===255&&bytes[1]===216&&bytes[2]===255?'image/jpeg':bytes.toString('ascii',0,4)==='RIFF'&&bytes.toString('ascii',8,12)==='WEBP'?'image/webp':null;
  if(!type)throw new Error('车端封面格式暂不支持');
  return {bytes,type};
}

export class MusicPlayer {
  constructor(session){this.session=session;this.reset();}
  reset(){this.views=new Map();this.pending=new Map();this.controlBusy=false;}
  view(did){
    if(!this.views.has(did))this.views.set(did,{did,active:false,track:null,playlist:[],playState:null,position:0,positionAt:Date.now(),lyrics:[],lyricState:'empty',coverState:'empty',coverRevision:0,resourceRevision:0,errors:[]});
    return this.views.get(did);
  }
  supported(did,iid,kind='action'){return Boolean(this.session.ddfs.get(did)?.entries.some(e=>e.iid===iid&&e.kind===kind));}
  device(did){
    this.session.requireReady(); did=text(did,'目标设备 DID');const d=this.session.devices.get(did);
    if(d?.deviceType!=='carDevice'||d.status!==1)throw new LabError('请先连接在线车辆',409);return did;
  }
  state(did){
    const d=did||[...this.session.devices.values()].find(d=>d.deviceType==='carDevice'&&d.status===1)?.did;
    if(!d)return {active:false,track:null,playlist:[],lyrics:[],connected:false,controls:{}};
    const {coverData,resourceRevision,...view}=this.view(d);
    return {...view,connected:this.session.connection==='ready'&&this.session.devices.get(d)?.status===1,
      controls:{toggle:this.supported(d,MUSIC.toggle),previous:this.supported(d,MUSIC.switch),next:this.supported(d,MUSIC.switch)}};
  }
  changed(label,data={}){this.session.log('system',label,data);}
  async action(did,iid,inputs=[]){
    const client=this.session.requireReady(),epoch=this.session.epoch;
    if(!this.supported(did,iid))throw new LabError('当前车辆未声明该音乐功能',409);
    const command=spec.action(++this.session.specId,did,iid,inputs),raw=await client.publishSpec(command);
    if(epoch!==this.session.epoch)throw new LabError('音乐连接已变化，已忽略旧回复',409);
    const result=this.session.acceptSpec(raw,'response');
    this.changed('音乐请求结果',{did,iid,business:result.business});
    if(result.business!=='success')throw new LabError(result.message?.result?.codeMsg||`音乐请求未成功：${result.message?.result?.code??'结果未确认'}`);
    return result.message.result;
  }
  async start(input){
    const did=this.device(input.did),view=this.view(did);
    if(this.pending.has(did))return this.pending.get(did);
    const epoch=this.session.epoch;
    const work=(async()=>{
      if(!this.session.ddfs.has(did))await this.session.syncDdf({did});
      if(epoch!==this.session.epoch)throw new LabError('音乐连接已变化',409);
      view.active=true;view.errors=[];
      if(view.lyricState!=='ready')view.lyricRequested=null;
      if(view.coverState!=='ready')view.coverRequested=null;
      const events=[MUSIC.detail,MUSIC.list,MUSIC.progress,MUSIC.cover,MUSIC.lyric].filter(iid=>this.supported(did,iid,'event'));
      if(events.length) {
        const ack=await this.session.subscribe({did,iids:events,events:true});
        if(ack.business!=='success')view.errors.push('音乐事件订阅未全部确认');
      }
      for(const iid of [MUSIC.detailQuery,MUSIC.listQuery,MUSIC.progressQuery]) {
        if(!this.supported(did,iid))continue;
        try{await this.action(did,iid);}catch(error){if(epoch!==this.session.epoch)throw error;view.errors.push(error.message);}
      }
      if(epoch===this.session.epoch)this.resources(did);
      return this.state(did);
    })();
    this.pending.set(did,work);
    try{return await work;}finally{if(this.pending.get(did)===work)this.pending.delete(did);}
  }
  accept(message){
    if(!message||typeof message!=='object')return;
    const properties=message.method==='properties_changed_v3'?message.params:Array.isArray(message.result)?message.result:[];
    for(const p of properties??[]){
      if(p.iid!==MUSIC.status||!this.views.has(p.did)||p.code!==undefined&&p.code!==200)continue;
      this.setProgress(this.view(p.did),undefined,p.value);
    }
    const event=message.method==='event_occurred_v3'?message.params:null;
    if(!event||typeof event.did!=='string')return;
    const view=this.view(event.did),args=values(event.arguments);
    if(event.iid===MUSIC.detail){
      const detail=args[0];if(!detail||typeof detail!=='object'||Array.isArray(detail))return;
      const id=string(detail.id);if(!id)return;
      if(view.track?.id!==id){++view.resourceRevision;view.coverData=null;view.coverState='empty';view.lyrics=[];view.lyricState='empty';view.lyricRequested=null;view.coverRequested=null;view.position=0;view.positionAt=Date.now();}
      view.track={id,name:string(detail.name),author:string(detail.author),source:string(detail.pkgName),duration:milliseconds(detail.totalTime),playable:detail.playable!==false,supportLyric:detail.supportLyric!==false};
      this.setProgress(view,detail.playTime,detail.playState);
      if(typeof detail.lyric==='string'&&detail.lyric.trim()&&!view.lyrics.some(l=>l.words)){view.lyrics=parseLrc(detail.lyric);view.lyricState=view.lyrics.length?'ready':'empty';}
      if(view.active)this.resources(event.did);
    }else if(event.iid===MUSIC.list&&Array.isArray(args[0])){
      view.playlist=args[0].slice(0,200).map(d=>({id:string(d.id),name:string(d.name),author:string(d.author),playable:d.playable!==false}));
    }else if(event.iid===MUSIC.progress){
      if(view.track&&string(args[2])&&string(args[2])!==view.track.id)return;
      this.setProgress(view,args[0],args[1]);
    }else if(event.iid===MUSIC.cover){
      if(view.track?.id!==string(args[0]))return;
      view.coverRequested=null;if(view.active)this.resources(event.did);
    }else if(event.iid===MUSIC.lyric){
      if(view.track?.id!==string(args[1]))return;
      if(args[0]===0){view.lyrics=parseLyrics(args[2],args[3]);view.lyricState=view.lyrics.length?'ready':'empty';}
      else {view.lyrics=[];view.lyricState='unavailable';}
    }
  }
  setProgress(view,position,status){
    const now=Date.now(),elapsed=view.playState===1?Math.max(0,now-view.positionAt):0;
    view.position=position===undefined?Math.min(view.track?.duration||Infinity,view.position+elapsed):milliseconds(position);
    view.positionAt=now;if(status===1||status===2)view.playState=status;
  }
  resources(did){
    const view=this.view(did),track=view.track;if(!view.active||!track||this.session.connection!=='ready')return;
    const epoch=this.session.epoch,revision=view.resourceRevision;
    const current=()=>epoch===this.session.epoch&&this.views.get(did)===view&&view.resourceRevision===revision&&view.track?.id===track.id;
    if(view.lyricRequested!==track.id&&view.lyricState!=='ready'){
      view.lyricRequested=track.id;view.lyricState=track.supportLyric?'loading':'unavailable';
      if(track.supportLyric&&this.supported(did,MUSIC.lyricQuery)){
        this.action(did,MUSIC.lyricQuery,[track.id]).then(()=>{
          if(!current()||view.lyricState!=='loading')return;
          const timer=setTimeout(()=>{if(current()&&view.lyricState==='loading'){view.lyricState='unavailable';this.changed('车端暂未提供歌词',{did});}},8000);timer.unref();
        }).catch(error=>{if(current()){view.lyricState='unavailable';this.changed('歌词查询失败',{did,message:error.message});}});
      }else if(track.supportLyric)view.lyricState='unavailable';
    }
    if(view.coverRequested!==track.id){
      view.coverRequested=track.id;view.coverState='loading';
      (async()=>{
        let image,error;
        if(this.supported(did,MUSIC.coverQuery))try{
          const result=await this.action(did,MUSIC.coverQuery,[1]);image=imageBytes(result.out?.[0]?.value);
        }catch(e){error=e;}
        if(!current())return;
        if(!image)try{
          const result=await this.session.requireReady().getData(1,track.id);
          if(result.code!==200||result.stringKey!==track.id)throw new Error(`封面回复无效：${result.code}`);
          image=imageBytes(result.data);
        }catch(e){error=e;}
        if(!current())return;
        if(image){view.coverData=image;view.coverState='ready';++view.coverRevision;this.changed('音乐封面已更新',{did,bytes:image.bytes.length});}
        else{view.coverState='unavailable';this.changed('车端暂未提供封面',{did,message:error?.message});}
      })().catch(error=>{if(current()){view.coverState='unavailable';this.changed('封面加载失败',{did,message:error.message});}});
    }
  }
  cover(did,trackId){
    const view=this.views.get(did);
    if(!view||view.track?.id!==trackId||!view.coverData)throw new LabError('该歌曲封面尚不可用',404);
    return view.coverData;
  }
  async control(input){
    const did=this.device(input.did),view=this.view(did);
    if(!view.active)throw new LabError('请先同步播放器',409);
    if(!view.track||view.track.playable===false)throw new LabError('当前音源没有可控制的歌曲',409);
    const command={toggle:[MUSIC.toggle,[]],previous:[MUSIC.switch,[1]],next:[MUSIC.switch,[2]]}[input.operation];
    if(!command)throw new LabError('不支持的音乐控制');
    if(this.controlBusy)throw new LabError('上一条音乐命令尚未返回，请稍候',409);
    const lock={};this.controlBusy=lock;
    try{await this.action(did,...command);return {accepted:true,state:this.state(did)};}
    finally{if(this.controlBusy===lock)this.controlBusy=false;}
  }
}
