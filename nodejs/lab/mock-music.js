import { readFileSync } from 'node:fs';
import { MUSIC } from './music.js';

const covers=[0,1,2].map(n=>readFileSync(new URL(`./fixtures/music-cover-${n}.png`,import.meta.url)));
const tracks=[
  {id:'demo-road',name:'沿途有光',author:'本地演示',totalTime:192000,lyric:'[00:00.00]车窗外的风，轻轻吹过\n[00:08.00]把今天的烦恼留在身后\n[00:16.00]沿途有光，慢慢向前走\n[00:24.00]每一段旅途，都值得停留\n[00:32.00]听见远方，也听见自己'},
  {id:'demo-night',name:'城市入夜',author:'本地演示',totalTime:214000,lyric:'[00:00.00]城市入夜，灯火渐亮\n[00:10.00]一段旋律，陪在身旁\n[00:20.00]把匆忙交给晚风\n[00:30.00]把心安带回家'},
  {id:'demo-home',name:'回家这条路',author:'本地演示',totalTime:168000,lyric:'[00:00.00]回家的路，熟悉的光\n[00:12.00]转过街角，就是日常\n[00:24.00]平凡的每一天\n[00:36.00]都有温柔在回响'},
];
export const musicModules=[
  {iid:14,services:[{iid:1,properties:[{iid:2,name:'media-playback-status',description:'媒体播放状态',access:['read','notify'],'value-list':[{value:1,description:'播放中'},{value:2,description:'暂停'}]}],
    actions:[3,4,5,6,9,10,11,14].map(iid=>({iid,name:`music-action-${iid}`})),events:[7,8,13,16,17].map(iid=>({iid,name:`music-event-${iid}`}))}]},
  {iid:26,services:[{iid:4,actions:[{iid:2,name:'music-cover-image-original-data'}]}]},
];
export function mockMusic(did,sendEvent,sendProperty){
  let index=0,position=18000,playing=true,last=Date.now();
  const current=()=>tracks[index];
  const tick=()=>{const now=Date.now();if(playing)position=Math.min(current().totalTime,position+now-last);last=now;};
  const event=(iid,args)=>sendEvent({did,iid,arguments:args.map(value=>({value}))});
  const detail=()=>{tick();event(MUSIC.detail,[{...current(),lyric:'',playTime:Math.floor(position),playState:playing?1:2,pkgName:'local.protocol.demo',playable:true,supportLyric:true}]);};
  const progress=()=>{tick();event(MUSIC.progress,[Math.floor(position),playing?1:2,current().id]);};
  const timer=setInterval(()=>{if(playing)progress();},1000);timer.unref();
  return {
    status(){return playing?1:2;},
    cover(id){return covers[Math.max(0,tracks.findIndex(t=>t.id===id))];},
    close(){clearInterval(timer);},
    action(iid,inputs){
      let out=[];
      if(iid===MUSIC.toggle){tick();playing=!playing;sendProperty(MUSIC.status,playing?1:2);progress();}
      else if(iid===MUSIC.switch){if(![1,2].includes(inputs[0]))return {did,iid,code:-4013};index=(index+(inputs[0]===1?tracks.length-1:1))%tracks.length;position=0;last=Date.now();detail();event(MUSIC.cover,[current().id]);progress();}
      else if(iid==='14.1.10'){
        const choice=tracks.findIndex(t=>t.id===inputs[0]);
        if(choice<0)return {did,iid,code:-4013};
        index=choice;position=0;last=Date.now();detail();event(MUSIC.cover,[current().id]);progress();
      }
      else if(iid==='14.1.11'){
        if(!Number.isInteger(inputs[0]) || inputs[0]<0 || inputs[0]>current().totalTime)return {did,iid,code:-4013};
        position=inputs[0];last=Date.now();progress();
      }
      else if(iid===MUSIC.detailQuery)detail();
      else if(iid===MUSIC.listQuery)event(MUSIC.list,[tracks.map(t=>({id:t.id,name:t.name,author:t.author,playable:true})),'local.protocol.demo']);
      else if(iid===MUSIC.progressQuery)progress();
      else if(iid===MUSIC.lyricQuery){const track=tracks.find(t=>t.id===inputs[0]);event(MUSIC.lyric,[track?0:-1,inputs[0],track?.lyric??'','']);}
      else if(iid===MUSIC.coverQuery)out=[{value:covers[index].toString('hex')}];
      else return null;
      return {did,iid,code:200,out};
    }
  };
}
