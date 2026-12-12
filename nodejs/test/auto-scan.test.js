import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { LabSession } from '../lab/session.js';
import { startLab } from '../lab/server.js';
import { mockDid } from '../lab/mock.js';

async function until(predicate, message = 'condition', timeout = 4000) {
  const end = Date.now() + timeout;
  while (!predicate()) { if (Date.now() > end) throw new Error('Timed out: ' + message); await new Promise(r => setTimeout(r, 10)); }
}
const settled = lab => [...lab.autoScan.jobs.values()].every(j => ['done','partial','error'].includes(j.phase));

test('default connection discovers, reads and subscribes without selections; pause and resume work over TLS', async t => {
  const temp = await mkdtemp(join(tmpdir(), 'lab-auto-'));
  const app = await startLab({ port: 0, capturesDir: temp });
  t.after(async () => { await app.close(); await rm(temp, { recursive:true, force:true }); });
  const b = await (await fetch(app.url + '/api/bootstrap')).json();
  const post = async (path, body) => {
    const r = await fetch(app.url + '/api/' + path, { method:'POST', headers:{'Content-Type':'application/json','X-Lab-Token':b.token}, body:JSON.stringify(body) });
    assert.equal(r.status, 200); return r.json();
  };
  await post('connect', { mode:'demo' });
  await until(() => app.session.autoScan.jobs.size === 1 && settled(app.session));
  const job = app.session.autoScan.state().jobs[0];
  assert.equal(job.phase, 'done'); assert.equal(job.capabilities, 6);
  assert.equal(Object.keys(job.read).length, 5); assert.equal(Object.keys(job.properties).length, 5);
  assert.equal(app.session.values.get(mockDid)['7.2.3'].value, 24);
  assert.equal(app.session.writeEnabled, false);
  const commands = () => app.session.records.filter(r => r.direction === 'out' && r.message.publishSpec).map(r => JSON.parse(r.message.publishSpec.spec));
  assert.ok(commands().every(c => ['get_properties_v3','subscribe_properties_v3'].includes(c.method)));
  const before = commands().length;
  app.session.acceptDevices([...app.session.devices.values()]);
  app.session.acceptDevices({ did:mockDid, status:1 });
  assert.equal(app.session.devices.get(mockDid).deviceType,'carDevice');
  await new Promise(r => setTimeout(r, 30)); assert.equal(commands().length, before);
  await post('auto-scan', { enabled:false });
  assert.equal(app.session.autoScan.enabled, false); assert.equal(app.session.autoScan.owned.size, 0);
  assert.ok(Object.values(job.properties).every(v => v.status === 'paused'));
  assert.ok(commands().some(c => c.method === 'unsubscribe_properties_v3'));
  await post('auto-scan', { enabled:true });
  await until(() => settled(app.session));
  assert.equal(app.session.autoScan.state().jobs[0].phase, 'done');
  await post('disconnect', {});
  assert.equal(app.session.autoScan.jobs.size, 0); assert.equal(app.session.autoScan.owned.size, 0);
});

function fakeLab(entries, publish) {
  const lab = new LabSession({ capturesDir:tmpdir() });
  lab.connection = 'ready'; lab.mode = 'demo';
  lab.client = { publishSpec:publish, close() {} };
  lab.devices.set('car-test', { did:'car-test', model:'micar.car.test', status:1 });
  lab.syncDdf = async ({did}) => { lab.ddfs.set(did, { entries }); return {readable:true}; };
  return lab;
}
const property = (iid, access = ['read','notify']) => ({ iid, kind:'property', definition:{access} });
function ack(command) {
  if (command.method === 'get_properties_v3') return JSON.stringify({result:command.params.map(p => ({...p,code:p.iid==='1.1.2'?205:200,value:42}))});
  return JSON.stringify({result:{did:command.params.did,sub_result:command.params.iid.map(iid=>({iid,code:200}))}});
}

test('batch scan honors DDF access, isolates device failure, subscribes events and keeps per-IID errors', async () => {
  const entries = Array.from({length:61},(_,n)=>property(`1.1.${n+1}`));
  entries.push(property('1.3.1',['write']), {iid:'1.3.2',kind:'action',definition:{}}, {iid:'1.2.1',kind:'event',definition:{}});
  const commands = [];
  const lab = fakeLab(entries, async command => { commands.push(command); return ack(command); });
  lab.devices.set('fridge-test', {did:'fridge-test',model:'cariot.cafridge.test',status:1});
  const sync = lab.syncDdf;
  lab.syncDdf = async input => { if(input.did==='fridge-test') throw new Error('DDF timeout'); return sync(input); };
  lab.autoScan.discover();
  await until(()=>settled(lab));
  const car = lab.autoScan.jobs.get('car-test');
  assert.equal(car.phase,'partial'); assert.equal(car.read['1.1.2'].code,205);
  assert.equal(lab.values.get('car-test')['1.1.2'],undefined);
  assert.equal(Object.keys(car.read).length,61); assert.equal(Object.keys(car.properties).length,61);
  assert.equal(car.events['1.2.1'].status,'success'); assert.equal(car.read['1.3.1'],undefined);
  assert.equal(lab.autoScan.jobs.get('fridge-test').phase,'error');
  assert.ok(commands.every(c=>['get_properties_v3','subscribe_properties_v3','subscribe_events_v3'].includes(c.method)));
  assert.ok(commands.every(c=>(Array.isArray(c.params)?c.params:c.params.iid).length<=20));
  const count=commands.length; lab.autoScan.discover(); assert.equal(commands.length,count);
  lab.devices.set('new-screen',{did:'new-screen',model:'mirear.screen.test',status:1});
  lab.autoScan.discover();
  await until(()=>settled(lab)); assert.equal(lab.autoScan.jobs.get('new-screen').capabilities,64);
  lab.acceptSpec({method:'event_occurred_v3',params:{did:'car-test',iid:'1.2.1',arguments:[{value:'title'}]}},'report');
  assert.deepEqual(lab.events.get('car-test')['1.2.1'].value,[{value:'title'}]);
  lab.autoScan.reset();
});

test('pause during an in-flight subscription waits and then cancels it without new reads', async () => {
  let release, started = false; const commands=[];
  const lab = fakeLab([property('1.1.1')], async command => {
    commands.push(command);
    if(command.method==='subscribe_properties_v3') { started=true; await new Promise(r=>{release=r;}); }
    return ack(command);
  });
  lab.autoScan.discover(); await until(()=>started);
  const stopping=lab.autoScan.setEnabled(false); release(); await stopping;
  assert.equal(lab.autoScan.owned.size,0); assert.equal(lab.autoScan.stopping,false);
  assert.deepEqual(commands.map(c=>c.method),['get_properties_v3','subscribe_properties_v3','unsubscribe_properties_v3']);
});

test('disconnect invalidates pending discovery; stale DDF replies cannot cause property requests', async () => {
  let release; const commands=[];
  const lab=fakeLab([property('1.1.1')],async c=>{commands.push(c);return ack(c);});
  lab.syncDdf=()=>new Promise(r=>{release=r;});
  lab.autoScan.discover(); await until(()=>Boolean(release));
  await lab.disconnect(); release({readable:true});
  await until(()=>lab.autoScan.tasks.size===0);
  assert.equal(commands.length,0); assert.equal(lab.autoScan.jobs.size,0); assert.equal(lab.writeEnabled,false);
});
