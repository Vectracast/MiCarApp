const $ = id => document.getElementById(id);
let token, registry = [], state, selectedDid = '', lastSeq = 0, records = [], preview;
let tableSignature = '', deviceSignature = '', connectionId, refreshing = false;
const checked = new Set();
const names = {
  temperature: '主驾目标温度', rearACTemperature: '后排目标温度', passengerTemperature: '副驾目标温度', insideTemperature: '车内温度',
  hevcOutsideTemperature: '车外温度', windSpeed: '前排风速', rearWindSpeed: '后排风速', frontSwitchState: '前排空调开关', rearSwitchState: '后排空调开关',
  autoMode: '前排自动模式', rearAutoMode: '后排自动模式', rearManualWindSpeed: '后排手动风速', frontAutoWindSpeed: '前排自动风速',
  rearAutoWindSpeed: '后排自动风速', frontWindowDefogDefrost: '前风挡除雾', gear: '挡位', powerMode: '电源模式',
  row2LeftSeatHeatingLevel: '二排左座椅加热', row2RightSeatHeatingLevel: '二排右座椅加热', row2LeftSeatVentilationLevel: '二排左座椅通风', row2RightSeatVentilationLevel: '二排右座椅通风',
};
const kindNames = { property: '属性', action: '动作', event: '事件' };
function node(tag, text, className) { const n = document.createElement(tag); if (text !== undefined) n.textContent = text; if (className) n.className = className; return n; }
const pretty = value => JSON.stringify(value, null, 2);
const time = date => new Date(date).toLocaleTimeString('zh-CN', { hour12: false });
function notify(message, error = false) { $('notice').textContent = message; $('notice').classList.toggle('error', error); }
async function api(path, body) {
  const response = await fetch('/api/' + path, { method: body === undefined ? 'GET' : 'POST', headers: { 'X-Lab-Token': token ?? '', ...(body === undefined ? {} : { 'Content-Type': 'application/json' }) },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }), cache: 'no-store' });
  const value = await response.json(); if (!response.ok) throw new Error(value.error || `请求失败：${response.status}`); return value;
}
async function run(button, work) {
  if (button.disabled) return;
  button.disabled = true;
  try { await work(); }
  catch (error) { notify(error.message, true); }
  finally { button.disabled = false; await refresh().catch(() => {}); }
}
function did() { if (!selectedDid) throw new Error('请先选择设备或填写手动 DID'); return selectedDid; }
function selectedIids() { if (!checked.size) throw new Error('请先勾选需要读取或订阅的属性'); return [...checked]; }
function updateEnvironment() {
  const vehicle = $('mode-vehicle').checked;
  $('vehicle-fields').disabled = !vehicle;
  $('vehicle-fields').hidden = !vehicle;
  $('connect-button').textContent = vehicle ? '连接车机' : '启动模拟车机';
  $('mode-help').textContent = vehicle ? '先连接车辆热点，再扫描或手动填写车机 IP。' : '先试跑完整流程。模拟数据不会用于实车。';
}
for (const radio of document.querySelectorAll('input[name=mode]')) radio.addEventListener('change', updateEnvironment);
updateEnvironment();

$('connect-form').addEventListener('submit', event => {
  event.preventDefault();
  run($('connect-button'), async () => {
    notify('正在连接，请稍候…');
    const mode = $('mode-demo').checked ? 'demo' : 'vehicle';
    const data = { mode, host: $('host').value.trim(), port: Number($('port').value), packageName: $('package-name').value.trim(),
      signature: $('signature').value.trim(), serverFingerprint: $('server-fingerprint').value.trim(), insecureSkipVerify: $('skip-verify').checked };
    acceptState(await api('connect', data));
    notify(mode === 'demo' ? '模拟车机已连接。选择“同步 DDF”开始验证。' : '应用鉴权与设备订阅完成。选择设备后同步 DDF。');
  });
});
$('disconnect').addEventListener('click', () => run($('disconnect'), async () => {
  await api('disconnect', {}); notify('已断开连接；写入模式已关闭。');
}));
$('discover').addEventListener('click', () => run($('discover'), async () => {
  notify('正在查询 _mis._tcp.local，约需4秒…');
  const result = await api('discover', {}); $('discovery-results').replaceChildren();
  if (!result.services.length) $('discovery-results').textContent = '没有发现 MIS 服务。请检查热点连接，也可手动填 IP。';
  for (const service of result.services) {
    const addresses = service.addresses.filter(ip => !ip.includes(':')).concat(service.addresses.filter(ip => ip.includes(':')));
    for (const address of addresses) {
      const button = node('button', `${service.txt.dev_name || service.instance} · ${address}`); button.type = 'button';
      button.addEventListener('click', () => { $('host').value = address; $('port').value = service.proxyPort; notify(`已选择 ${address}，尚未建立连接。`); });
      $('discovery-results').append(button);
    }
  }
  notify(`发现${result.services.length}个服务。点击地址带入连接表单。`);
}));
$('probe').addEventListener('click', () => run($('probe'), async () => {
  const result = await api('probe', { host: $('host').value.trim(), port: Number($('port').value) });
  if (!result.fingerprint) throw new Error('对端未提供可读取的证书');
  $('server-fingerprint').value = result.fingerprint;
  $('probe-result').textContent = `${result.protocol} · ${result.subject?.CN ?? '无 CN'} · 有效至 ${result.validTo ?? '未知'}`;
  notify('已取得当前端点的 TLS 证书指纹。尚未发送 AUTH。');
}));
function chooseDevice(value) {
  selectedDid = value; checked.clear(); tableSignature = ''; $('device').value = value; updateDevice(); renderTable();
}
$('device').addEventListener('change', () => chooseDevice($('device').value));
$('use-did').addEventListener('click', () => {
  const value = $('manual-did').value.trim(); if (!value) return notify('请填写手动 DID', true);
  let option = [...$('device').options].find(o => o.value === value);
  if (!option) { option = node('option', `手动 DID · ${value}`); option.value = value; $('device').append(option); }
  chooseDevice(value); notify('已选择手动 DID；设备在线状态尚未确认。');
});
$('sync-ddf').addEventListener('click', () => run($('sync-ddf'), async () => {
  const result = await api('sync-ddf', { did: did() });
  if (result.state === 'unsupported') notify('对端代理版本不支持 DDF 同步，可导入已有 DDF 或使用内置映射验证。');
  else if (!result.readable) notify('对端回复没有新文件，本地也没有可用缓存。请取得或导入 DDF。', true);
  else notify(result.parseError ? `DDF 文件可读，但层级解析失败：${result.parseError}` : `已加载 DDF，共${result.count}项能力。`, Boolean(result.parseError));
}));
$('ddf-file').addEventListener('change', () => run($('use-did'), async () => {
  const file = $('ddf-file').files[0]; if (!file) return;
  if (file.size > 16 * 1024 * 1024) throw new Error('DDF 文件不能超过16 MiB');
  const document = JSON.parse(await file.text());
  const result = await api('import-ddf', { did: did(), document });
  notify(result.parseError ? `文件已导入，但能力解析失败：${result.parseError}` : `已导入${result.count}项 DDF 定义。`, Boolean(result.parseError));
}));
function download(value, filename) {
  const url = URL.createObjectURL(new Blob([pretty(value)], { type: 'application/json' }));
  const a = node('a'); a.href = url; a.download = filename; a.click(); setTimeout(() => URL.revokeObjectURL(url), 1000);
}
$('download-ddf').addEventListener('click', () => run($('download-ddf'), async () => {
  download(await api('ddf?did=' + encodeURIComponent(did())), 'vehicle-ddf.json'); notify('已下载原始 DDF（含设备自身的原始定义）。');
}));
$('export-report').addEventListener('click', () => run($('export-report'), async () => {
  download(await api('export'), 'protocol-lab-' + new Date().toISOString().replaceAll(':', '-') + '.json'); notify('脱敏报告已导出。');
}));
function rows() {
  const device = state?.devices.find(d => d.did === selectedDid), type = device?.deviceType;
  const map = new Map();
  for (const entry of registry) {
    if (type && type !== 'unknown' && entry.deviceType && entry.deviceType !== type) continue;
    const key = `${entry.kind}:${entry.iid}`;
    if (!map.has(key)) map.set(key, { ...entry, label: names[entry.name] ?? entry.name });
  }
  for (const entry of state?.ddfs[selectedDid]?.entries ?? []) {
    const key = `${entry.kind}:${entry.iid}`, previous = map.get(key);
    map.set(key, { ...previous, ...entry, label: entry.definition?.comment || names[entry.name] || entry.description || entry.name || previous?.label || entry.iid, confirmed: true });
  }
  const q = $('search').value.trim().toLowerCase(), kind = $('kind').value;
  return [...map.values()].filter(e => (kind === 'all' || kind === e.kind) && (!$('ddf-only').checked || e.confirmed) &&
    `${e.label} ${e.name ?? ''} ${e.iid} ${e.key ?? ''}`.toLowerCase().includes(q)).sort((a, b) => Number(b.confirmed ?? false) - Number(a.confirmed ?? false) || a.iid.localeCompare(b.iid, undefined, { numeric: true }));
}
function observation(iid, kind) { return (kind === 'event' ? state?.events : state?.values)?.[selectedDid]?.[iid]; }
function renderTable() {
  const data = rows(), body = document.createDocumentFragment();
  for (const entry of data) {
    const row = node('tr'), selection = node('td');
    if (entry.kind === 'property') {
      const checkbox = node('input'); checkbox.type = 'checkbox'; checkbox.checked = checked.has(entry.iid); checkbox.name = 'selectedIid'; checkbox.value = entry.iid;
      checkbox.setAttribute('aria-label', `选择${entry.label} ${entry.iid}`);
      checkbox.addEventListener('change', () => { checkbox.checked ? checked.add(entry.iid) : checked.delete(entry.iid); updateSelection(); });
      const target = node('label', undefined, 'selection-target'); target.append(checkbox); selection.append(target);
    }
    const title = node('th', entry.label); title.scope = 'row'; title.append(node('small', `${entry.iid} · ${kindNames[entry.kind]}`));
    const valueCell = node('td'), value = observation(entry.iid, entry.kind);
    valueCell.append(node('span', value ? JSON.stringify(value.value) : '尚未观测', 'table-value'));
    if (value) valueCell.append(node('span', ` ${time(value.at)} · ${value.source === 'report' ? '上报' : value.source === 'event' ? '事件' : '读取'}`, 'value-time'));
    const sourceCell = node('td'); sourceCell.append(node('span', entry.confirmed ? 'DDF 已声明' : '内置映射', `badge${entry.confirmed ? ' ready' : ''}`));
    const access = entry.definition?.access, range = entry.definition?.['value-range'];
    sourceCell.append(node('span', entry.confirmed ? [Array.isArray(access) ? access.join(' / ') : entry.definition?.format, range ? `范围 ${JSON.stringify(range)}` : ''].filter(Boolean).join(' · ') : '待目标设备核对', 'source-hint'));
    const auto = state?.automation?.jobs.find(j => j.did === selectedDid), subscription = (entry.kind === 'event' ? auto?.events : auto?.properties)?.[entry.iid], reading = auto?.read[entry.iid];
    if (subscription) sourceCell.append(node('span', subscription.status === 'success' ? '已自动订阅' : subscription.status === 'paused' ? '已取消自动订阅' : `订阅${subscription.status === 'unknown' ? '未确认' : '失败'}${subscription.code === undefined ? '' : ' · ' + subscription.code}`, 'source-hint'));
    if (reading?.status === 'error') sourceCell.append(node('span', `读取失败${reading.code === undefined ? '' : ' · ' + reading.code}`, 'source-hint'));
    const actionCell = node('td'), actions = node('div', undefined, 'row-actions');
    if (entry.kind === 'property') {
      const read = node('button', '读取', 'quiet'); read.type = 'button'; read.addEventListener('click', () => run(read, () => readIids([entry.iid]))); actions.append(read);
    }
    const configure = node('button', entry.kind === 'event' ? '订阅' : '配置', 'secondary'); configure.type = 'button';
    configure.addEventListener('click', () => entry.kind === 'event' ? run(configure, async () => {
      showResult(await api('subscribe', { did: did(), iids: [entry.iid], events: true }));
    }) : configureEntry(entry));
    actions.append(configure); actionCell.append(actions); row.append(selection, title, valueCell, sourceCell, actionCell); body.append(row);
  }
  if (!data.length) { const row = node('tr'), cell = node('td', '没有匹配的能力。可以调整筛选条件，或在下方手动输入 IID。', 'empty'); cell.colSpan = 5; row.append(cell); body.append(row); }
  $('capability-rows').replaceChildren(body); $('row-count').textContent = `${data.length}项 / ${data.filter(e => e.confirmed).length}项 DDF 已声明`; updateSelection();
}
function updateSelection() { $('selected-count').textContent = `已选${checked.size}项属性`; }
for (const id of ['search', 'kind', 'ddf-only']) $(id).addEventListener(id === 'search' ? 'input' : 'change', renderTable);
async function readIids(iids) { showResult(await api('read', { did: did(), iids })); }
$('read-selected').addEventListener('click', () => run($('read-selected'), () => readIids(selectedIids())));
for (const [id, unsubscribe] of [['subscribe-selected', false], ['unsubscribe-selected', true]]) $(id).addEventListener('click', () => run($(id), async () => {
  showResult(await api('subscribe', { did: did(), iids: selectedIids(), unsubscribe }));
}));
function showResult(result) {
  $('result').textContent = pretty(result.message ?? result);
  notify(result.business === 'success' ? '车端返回业务成功；属性值以读取结果或上报为准。' : result.business === 'error' ? '车端返回业务错误，请查看结果中的 code。' : '已收到响应，尚不能确认业务成功。', result.business === 'error');
}
function configureEntry(entry) {
  $('operation').value = entry.kind === 'action' ? 'action' : 'get'; $('request-iid').value = entry.iid; $('request-key').value = entry.key ?? '';
  const current = observation(entry.iid); if (current) $('request-value').value = JSON.stringify(current.value);
  $('request-inputs').value = '[]';
  $('definition-hint').textContent = `${entry.label} · ${entry.confirmed ? 'DDF 已声明' : '内置映射，待设备核对'}${entry.definition ? ' · ' + JSON.stringify(entry.definition) : ''}`;
  $('action-help').textContent = entry.parameterNames?.length ? `AICR 参数顺序：${entry.parameterNames.join('、')}。工具自动包装 ddfid/pair。` : '按参数顺序输入 JSON 数组，例如 [24]。';
  updateOperation(); $('request-title').scrollIntoView({ behavior: 'auto', block: 'start' }); $('request-iid').focus();
}
function updateOperation() { $('value-field').hidden = $('operation').value !== 'set'; $('inputs-field').hidden = $('operation').value !== 'action'; }
$('operation').addEventListener('change', updateOperation);
$('request-iid').addEventListener('input', () => { $('request-key').value = ''; $('action-help').textContent = '手动 IID 使用普通位置参数；AICR 动作请从能力表带入。'; });
$('enable-write').addEventListener('change', async () => {
  const enabled = $('enable-write').checked;
  try { await api('write-mode', { enabled }); notify(enabled ? '本次会话已开启写入/动作。每次请求仍需预览并确认发送。' : '已恢复只读模式。'); }
  catch (error) { $('enable-write').checked = false; notify(error.message, true); }
  await refresh().catch(() => {});
});
for (const id of ['request-value', 'request-inputs']) $(id).addEventListener('input', () => { $(id).setCustomValidity(''); $(id).removeAttribute('aria-invalid'); });
function parseField(id, array = false) {
  try { const value = JSON.parse($(id).value); if (array && !Array.isArray(value)) throw new Error(); return value; }
  catch { const message = array ? '请输入 JSON 数组，例如 [24] 或 []' : '请输入有效 JSON，例如 24、true 或 "文本"'; $(id).setCustomValidity(message); $(id).setAttribute('aria-invalid', 'true'); $(id).reportValidity(); throw new Error(message); }
}
$('request-form').addEventListener('submit', event => {
  event.preventDefault(); const button = event.submitter;
  run(button, async () => {
    const operation = $('operation').value, input = { operation, did: did(), iid: $('request-iid').value.trim() };
    if (operation === 'get') input.iids = [input.iid];
    if (operation === 'set') input.value = parseField('request-value');
    if (operation === 'action') { input.inputs = parseField('request-inputs', true); if ($('request-key').value) input.key = $('request-key').value; }
    preview = await api('preview', input);
    $('preview-json').textContent = pretty(preview.command); $('preview-mode').textContent = preview.mode === 'demo' ? '模拟车机' : '实车';
    $('preview-description').textContent = preview.hint + (preview.mutable ? '。请核对目标 DID、IID 和参数。' : '。');
    $('execute').textContent = preview.mutable ? '确认发送本次写入 / 动作' : '发送本次请求';
    $('preview-dialog').showModal();
  });
});
$('execute').addEventListener('click', () => run($('execute'), async () => {
  if (!preview) throw new Error('请重新预览请求');
  const pending = preview; preview = null;
  const result = await api('execute', { token: pending.token }); $('preview-dialog').close(); showResult(result);
}));
$('preview-dialog').addEventListener('close', () => { preview = null; $('preview-dialog').returnValue = ''; });

function updateDevice() {
  const device = state?.devices.find(d => d.did === selectedDid), ddf = state?.ddfs[selectedDid];
  $('device-detail').textContent = device ? `${device.model ?? '未知型号'} · ${device.status === 1 ? '在线' : device.status === null ? '状态未知' : '离线'} · DID ${device.did}` : selectedDid ? `手动 DID ${selectedDid} · 设备状态未知` : '设备上报后显示型号与在线状态。内置 IID 映射不等同于实车能力。';
  $('ddf-state').textContent = ddf ? `${ddf.entries.length}项 · ${ddf.source === 'import' ? '本地导入' : ddf.source === 'cache' ? '本地缓存' : '车端同步'}` : '尚无 DDF';
  $('ddf-state').className = `badge${ddf && !ddf.parseError ? ' ready' : ''}`;
}
let autoSignature = '';
function renderAutomation() {
  const auto = state?.automation, connected = state?.connection === 'ready';
  if (!auto) return;
  $('toggle-auto').textContent = auto.stopping ? '正在取消订阅…' : auto.enabled ? '暂停自动订阅' : '开启自动发现与订阅';
  $('toggle-auto').disabled = !connected || auto.stopping;
  $('rescan').disabled = !connected || !auto.enabled || auto.stopping || auto.active > 0;
  $('auto-badge').textContent = auto.stopping ? '正在停止' : auto.enabled ? auto.active ? '自动处理中' : '自动开启' : '已暂停';
  $('auto-badge').className = 'badge' + (auto.enabled ? ' ready' : '');
  const signature = JSON.stringify([auto, connected]); if (signature === autoSignature) return; autoSignature = signature;
  const jobs = auto.jobs, success = key => jobs.reduce((n, j) => n + Object.values(j[key]).filter(s => s.status === 'success').length, 0);
  const errors = jobs.reduce((n, j) => n + j.issues.length + ['read','properties','events'].reduce((count, key) => count + Object.values(j[key]).filter(s => s.status === 'error').length, 0), 0);
  $('auto-status').textContent = !connected ? '连接后自动扫描能力、读取并订阅，无需逐项选择。' : !auto.enabled ? '自动发现已暂停。已请求取消自动建立的订阅；结果见通信记录。' : !jobs.length ? '等待车机上报在线设备…' : `${auto.active ? '正在处理' : '本轮已结束'} · ${jobs.reduce((n,j)=>n+j.capabilities,0)}项能力 · 读取成功${success('read')}项 · 属性订阅${success('properties')}项 · 事件订阅${success('events')}项${errors ? ' · 有失败项，请查看设备详情' : ''}`;
  const progress = $('auto-progress'); progress.hidden = !connected || !jobs.length || !auto.enabled;
  progress.max = Math.max(jobs.length, 1); progress.value = jobs.filter(j => !['queued','ddf','reading','subscribing'].includes(j.phase)).length;
  const labels = {queued:'等待扫描',ddf:'正在同步能力',reading:'正在读取',subscribing:'正在订阅',done:'已完成',partial:'已完成，部分失败',error:'扫描失败',paused:'已暂停',offline:'设备离线'};
  const list = document.createDocumentFragment();
  for (const job of jobs) {
    const details = node('details'), summary = node('summary', `${job.name} · ${labels[job.phase] || job.phase} · ${job.capabilities}项能力`);
    const text = node('p', `已处理${job.completed}/${job.total}项读取/订阅请求。`, 'hint'); details.append(summary, text);
    for (const issue of job.issues) details.append(node('p', `${issue.operation}: ${issue.message}`, 'hint'));
    for (const key of ['read','properties','events']) for (const [iid, value] of Object.entries(job[key])) if (value.status === 'error' || value.status === 'unknown') details.append(node('p', `${{read:'读取',properties:'属性订阅',events:'事件订阅'}[key]} ${iid}：${value.code ?? value.message ?? '结果未确认'}`, 'hint'));
    list.append(details);
  }
  $('auto-devices').replaceChildren(list);
}
$('toggle-auto').addEventListener('click', () => run($('toggle-auto'), async () => { await api('auto-scan', { enabled: !state?.automation?.enabled }); notify('自动订阅设置已更新。'); }));
$('rescan').addEventListener('click', () => run($('rescan'), async () => { await api('rescan', {}); notify('已开始重新扫描全部在线设备，无需选择功能。'); }));
function acceptState(next) {
  if (state && next.seq < state.seq) return;
  state = next;
  if (next.connectionId !== connectionId) {
    connectionId = next.connectionId; records = []; selectedDid = ''; checked.clear();
    deviceSignature = ''; tableSignature = ''; preview = undefined;
    if ($('preview-dialog').open) $('preview-dialog').close();
    $('request-key').value = '';
    if (next.mode) {
      $('mode-vehicle').checked = next.mode === 'vehicle'; $('mode-demo').checked = next.mode === 'demo';
      if (next.host && next.mode === 'vehicle') $('host').value = next.host;
      updateEnvironment();
    }
  }
  const seen = new Set(records.map(r => r.seq));
  for (const entry of next.records) if (!seen.has(entry.seq)) records.push(entry);
  records = records.slice(-1000); lastSeq = next.seq;
  $('phase').textContent = next.phase; $('connection-badge').textContent = next.connection === 'ready' ? '已连接' : next.connection === 'connecting' ? '连接中' : '未连接';
  $('connection-badge').className = `badge${next.connection === 'ready' ? ' ready' : ''}`;
  $('mode-badge').textContent = next.mode === 'demo' ? '模拟车机' : next.mode === 'vehicle' ? '实车验证' : '本地工具';
  $('mode-badge').className = 'badge' + (next.mode === 'demo' ? ' demo' : ''); $('demo-strip').hidden = next.mode !== 'demo';
  $('stat-devices').textContent = next.devices.filter(d => d.status === 1).length || '—';
  $('stat-ddf').textContent = Object.values(next.ddfs).reduce((n, d) => n + d.entries.length, 0) || '—'; $('stat-version').textContent = next.version ?? '—';
  $('enable-write').checked = next.writeEnabled; $('read-only-badge').textContent = next.writeEnabled ? '写入已开启' : '只读模式'; $('read-only-badge').className = 'badge' + (next.writeEnabled ? ' demo' : '');
  const newDeviceSignature = JSON.stringify(next.devices);
  if (newDeviceSignature !== deviceSignature) {
    deviceSignature = newDeviceSignature;
    const options = next.devices.map(d => { const o = node('option', `${d.name || d.model || d.did} · ${d.status === 1 ? '在线' : d.status === null ? '未知' : '离线'}`); o.value = d.did; return o; });
    if (selectedDid && !next.devices.some(d => d.did === selectedDid)) { const o = node('option', `手动 DID · ${selectedDid}`); o.value = selectedDid; options.push(o); }
    if (!options.length) { const o = node('option', '连接后选择设备'); o.value = ''; options.push(o); }
    if (!selectedDid && next.devices.length) selectedDid = next.devices.find(d => d.deviceType === 'carDevice' && d.status === 1)?.did ?? next.devices[0].did;
    $('device').replaceChildren(...options); $('device').value = selectedDid;
  }
  updateDevice();
  renderAutomation();
  const signature = JSON.stringify([selectedDid, next.devices, next.ddfs, next.values, next.events, next.automation]);
  if (signature !== tableSignature) { tableSignature = signature; renderTable(); }
  renderLogs();
}
function renderLogs() {
  const filter = $('log-filter').value, visible = records.filter(r => filter === 'all' || filter === r.direction).slice(-200);
  const existing = new Set([...$('logs').children].map(n => Number(n.dataset.seq)));
  const expected = new Set(visible.map(r => r.seq));
  for (const child of [...$('logs').children]) if (!expected.has(Number(child.dataset.seq))) child.remove();
  for (const record of visible) {
    if (existing.has(record.seq)) continue;
    const details = node('details'); details.dataset.seq = record.seq;
    const summary = node('summary'); summary.append(node('span', time(record.time), 'log-time'), node('span', record.direction === 'out' ? '发出' : record.direction === 'in' ? '收到' : '状态', `direction ${record.direction}`), node('span', record.label));
    details.append(summary, node('pre', pretty(record.message), 'code')); $('logs').append(details);
  }
  if (!visible.length && !$('logs').children.length) $('logs').append(node('p', '暂时没有通信记录。', 'empty'));
  $('log-count').textContent = `${records.length}条 · 显示最新${visible.length}条`;
}
$('log-filter').addEventListener('change', () => { $('logs').replaceChildren(); renderLogs(); });
async function refresh() {
  if (!token || refreshing) return;
  refreshing = true;
  try { acceptState(await api('state?after=' + lastSeq)); }
  finally { refreshing = false; }
}
async function boot() {
  const bootstrap = await api('bootstrap'); token = bootstrap.token; registry = bootstrap.capabilities;
  $('package-name').value = bootstrap.identity.packageName;
  if (bootstrap.identity.available) { $('signature').value = bootstrap.identity.signature; $('signature-help').textContent = `已从${bootstrap.identity.source}读取 · ${bootstrap.identity.version}`; }
  else $('signature-help').textContent = bootstrap.identity.message;
  $('tool-version').textContent = `工具 v${bootstrap.toolVersion}`; acceptState(bootstrap.state);
  setInterval(() => refresh().catch(error => notify(`本机服务不可用：${error.message}。请检查启动工具的终端。`, true)), 1200);
}
boot().catch(error => notify(error.message, true));
