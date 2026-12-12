import test from 'node:test';
import assert from 'node:assert/strict';
import {mkdtemp,rm,readFile} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {startLab} from '../lab/server.js';
import {LabSession} from '../lab/session.js';
import {MUSIC,parseLrc,imageBytes} from '../lab/music.js';
import {mockDid} from '../lab/mock.js';
async function until(predicate){for(let i=0;i<100;i++){if(predicate())return;await new Promise(r=>setTimeout(r,10));}throw new Error('Music state not ready');}

test('music HTTP/TLS flow: real event shapes, local artwork, lyrics and direct transport controls',async t=>{
  const temp=await mkdtemp(join(tmpdir(),'lab-music-'));const app=await startLab({port:0,capturesDir:temp});
  t.after(async()=>{await app.close();await rm(temp,{recursive:true,force:true});});
  const b=await(await fetch(app.url+'/api/bootstrap')).json(),headers={'X-Lab-Token':b.token,'Content-Type':'application/json'};
  const request=async(path,body)=>{const r=await fetch(app.url+'/api/'+path,{method:body===undefined?'GET':'POST',headers,...(body===undefined?{}:{body:JSON.stringify(body)})});return {status:r.status,data:await r.json()};};
  assert.equal((await fetch(app.url+'/music')).status,200);
  await request('connect',{mode:'demo',musicDemo:true,autoScan:false});await until(()=>app.session.devices.size>0);
  const before=app.session.records.length;await request('music');assert.equal(app.session.records.length,before);
  const started=await request('music/start',{did:mockDid});assert.equal(started.status,200);
  await until(()=>app.session.music.state(mockDid).coverState==='ready'&&app.session.music.state(mockDid).lyricState==='ready');
  const state=app.session.music.state(mockDid);assert.equal(state.track.name,'沿途有光');assert.equal(state.playState,1);
  assert.equal(state.playlist.length,3);assert.ok(state.lyrics.some(l=>l.at===16000));
  assert.equal(state.coverData,undefined);assert.equal(app.session.writeEnabled,false);
  const cover=await fetch(app.url+'/api/music/cover?'+new URLSearchParams({did:mockDid,track:state.track.id}),{headers});
  assert.equal(cover.status,200);assert.equal(cover.headers.get('content-type'),'image/png');
  assert.equal(imageBytes(new Uint8Array(await cover.arrayBuffer())).type,'image/png');
  assert.equal((await fetch(app.url+'/api/music/cover?did='+mockDid+'&track=old-track',{headers})).status,404);
  assert.equal((await fetch(app.url+'/api/music')).status,403);
  let control=await request('music/control',{did:mockDid,operation:'toggle'});assert.equal(control.status,200);
  await until(()=>app.session.music.state(mockDid).playState===2);
  control=await request('music/control',{did:mockDid,operation:'next'});assert.equal(control.status,200);
  await until(()=>app.session.music.state(mockDid).track.id==='demo-night'&&app.session.music.state(mockDid).lyricState==='ready');
  assert.equal(app.session.music.state(mockDid).lyrics[0].text,'城市入夜，灯火渐亮');
  await request('music/control',{did:mockDid,operation:'previous'});await until(()=>app.session.music.state(mockDid).track.id==='demo-road');
  await request('music/control',{did:mockDid,operation:'toggle'});await until(()=>app.session.music.state(mockDid).playState===1);
  const count=app.session.records.length;
  assert.equal((await request('music/control',{did:mockDid,operation:'open-window'})).status,400);assert.equal(app.session.records.length,count);
  const commands=app.session.records.filter(r=>r.direction==='out'&&r.message.publishSpec).map(r=>JSON.parse(r.message.publishSpec.spec));
  assert.ok(commands.filter(c=>c.method==='action_v3').every(c=>Object.values(MUSIC).includes(c.params.iid)));
  assert.ok(!commands.some(c=>c.method==='set_properties_v3'));
  await request('disconnect',{});assert.equal((await request('music/control',{did:mockDid,operation:'next'})).status,409);
});

test('LRC timestamps, duplicate tags, plain text and untrusted markup remain text',()=>{
  const lines=parseLrc('[ar:Artist]\n[00:12.34][01:02.005]Hello <script>alert(1)</script>\n[02:03]Next\nplain text');
  assert.deepEqual(lines.map(l=>l.at),[12340,62005,123000,null]);
  assert.match(lines[0].text,/<script>/);assert.equal(lines[3].text,'plain text');assert.deepEqual(parseLrc(null),[]);
});

test('artwork accepts PNG/JPEG/WebP only, rejects HTML and oversized payloads',async()=>{
  const bytes=await readFile(new URL('../lab/fixtures/music-cover-0.png',import.meta.url));
  assert.equal(imageBytes(bytes.toString('hex')).type,'image/png');assert.equal(imageBytes(bytes.toString('base64')).type,'image/png');
  assert.throws(()=>imageBytes('<html>bad</html>'));assert.throws(()=>imageBytes(Buffer.alloc(8*1024*1024+1)));
});

test('old cover and lyric results cannot replace a newer song; resources deduplicate',async()=>{
  const lab=new LabSession({capturesDir:tmpdir()});lab.connection='ready';lab.client={};
  const did='test-car';lab.ddfs.set(did,{entries:[MUSIC.coverQuery].map(iid=>({iid,kind:'action'}))});
  const oldImage=await readFile(new URL('../lab/fixtures/music-cover-0.png',import.meta.url)),newImage=await readFile(new URL('../lab/fixtures/music-cover-1.png',import.meta.url));
  const requests=[];lab.music.action=async()=>new Promise(resolve=>requests.push(resolve));lab.music.view(did).active=true;
  const event=(id)=>({method:'event_occurred_v3',params:{did,iid:MUSIC.detail,arguments:[{value:{id,name:id,totalTime:100000,playTime:0,playState:1,supportLyric:false}}]}});
  lab.music.accept(event('old'));lab.music.resources(did);assert.equal(requests.length,1);
  lab.music.accept(event('new'));assert.equal(requests.length,2);
  requests[1]({out:[{value:newImage.toString('hex')}]});await until(()=>lab.music.state(did).coverState==='ready');
  requests[0]({out:[{value:oldImage.toString('hex')}]});await new Promise(r=>setTimeout(r,5));
  assert.deepEqual(lab.music.cover(did,'new').bytes,newImage);
  lab.music.accept({method:'event_occurred_v3',params:{did,iid:MUSIC.lyric,arguments:[{value:0},{value:'old'},{value:'[00:00]old lyrics'}]}});
  assert.equal(lab.music.state(did).lyrics.length,0);
});

test('failed transport command preserves playback state and concurrent toggles are rejected',async()=>{
  const lab=new LabSession({capturesDir:tmpdir()});lab.connection='ready';const did='test-car';let release;
  lab.client={publishSpec:()=>new Promise(r=>{release=r;})};lab.devices.set(did,{did,deviceType:'carDevice',status:1});lab.ddfs.set(did,{entries:[{iid:MUSIC.toggle,kind:'action'}]});
  Object.assign(lab.music.view(did),{active:true,track:{id:'track',playable:true},playState:1});
  const pending=lab.music.control({did,operation:'toggle'});
  await assert.rejects(lab.music.control({did,operation:'toggle'}),/尚未返回/);
  release(JSON.stringify({result:{did,iid:MUSIC.toggle,code:-4014,codeMsg:'能力不存在'}}));
  await assert.rejects(pending,/能力不存在/);assert.equal(lab.music.state(did).playState,1);assert.equal(lab.music.controlBusy,false);
});

test('karaoke timestamps preserve pauses, inline times, and text order',()=>{
  const expected=[{text:'向',at:12000,end:12300},{text:'前',at:12500,end:14000}];
  for(const example of ['[12000,2000]<0,300,0>向<500,1500,0>前','[12000,2000](12000,300,0)向(12500,1500,0)前','[12000,2000]向(12000,300)前(12500,1500)']){
    assert.deepEqual(parseLrc(example),[{at:12000,end:14000,text:'向前',words:expected}]);
  }
  assert.deepEqual(parseLrc('[00:12.00]<00:12.00>向<00:12.30>前<00:14.00>')[0].words,
    [expected[0],{text:'前',at:12300,end:14000}]);
  assert.deepEqual(parseLrc('[12000,2000]向前'),[{at:12000,end:14000,text:'向前'}]);
  assert.equal(parseLrc('[12000,2000]<0,300,0>向<9999,250,0>前')[0].words,undefined);
});

test('fourth lyric event argument enriches LRC, with fallback for missing or unsupported timing',()=>{
  const lab=new LabSession({capturesDir:tmpdir()}),did='test-car';
  const send=(iid,...args)=>lab.music.accept({method:'event_occurred_v3',params:{did,iid,arguments:args.map(value=>({value}))}});
  const regular='[00:01]向前\n[00:03]出发';
  send(MUSIC.detail,{id:'song',lyric:regular});
  send(MUSIC.lyric,0,'song',regular,'[1000,2000]<0,500,0>向<500,1500,0>前');
  assert.equal(lab.music.state(did).lyrics[0].words[1].at,1500);
  assert.equal(lab.music.state(did).lyrics[1].text,'出发');
  send(MUSIC.detail,{id:'song',lyric:regular});
  assert.equal(lab.music.state(did).lyrics[0].words.length,2);
  send(MUSIC.lyric,0,'song',regular,'unknown');
  assert.deepEqual(lab.music.state(did).lyrics,parseLrc(regular));
  send(MUSIC.lyric,0,'song','','[1000,2000]<0,500,0>向<500,1500,0>前');
  assert.equal(lab.music.state(did).lyrics[0].text,'向前');
});

test('vehicle bracketed karaoke tokens retain zero duration spaces, pauses, and sustained notes',()=>{
  const data='[00:02.000] [星 光] [星, ,光] [(2000,300,2300),(2300,0,2300),(2600,1200,3800)]';
  assert.deepEqual(parseLrc(data),[{at:2000,end:3800,text:'星 光',words:[
    {text:'星',at:2000,end:2300},{text:' ',at:2300,end:2300},{text:'光',at:2600,end:3800}
  ]}]);
  assert.equal(parseLrc(data.replace('3800','1890'))[0].words,undefined);
  assert.equal(parseLrc('[00:02.000] [星,光] [星,,,光] [(2000,300,2300),(2300,0,2300),(2600,1200,3800)]')[0].words[1].text,',');
});
