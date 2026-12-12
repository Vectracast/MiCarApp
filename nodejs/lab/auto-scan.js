const batches = (items, size = 20) => Array.from({ length: Math.ceil(items.length / size) }, (_, n) => items.slice(n * size, (n + 1) * size));
const busy = job => ['queued', 'ddf', 'reading', 'subscribing'].includes(job.phase);
const access = (entry, names) => entry.kind === 'property' && entry.definition.access?.some(a => names.includes(a));

// A read/subscribe-only worker. No property writes, actions, wildcard IID probing or polling loop.
export class AutoScan {
  constructor(session) { this.session = session; this.generation = 0; this.tasks = new Set(); this.reset(true); }
  reset(enabled = this.enabled) {
    ++this.generation; this.enabled = enabled; this.stopping = false;
    this.jobs = new Map(); this.owned = new Map(); this.running = 0;
  }
  state() {
    return { enabled: this.enabled, stopping: this.stopping, jobs: [...this.jobs.values()],
      active: [...this.jobs.values()].filter(busy).length };
  }
  changed(label, message = {}) { this.session.log('system', label, message); }
  discover({ force = false } = {}) {
    if (!this.enabled || this.stopping || this.session.connection !== 'ready') return;
    for (const device of this.session.devices.values()) {
      const previous = this.jobs.get(device.did);
      if (device.status !== 1) { if (previous && !busy(previous)) previous.phase = 'offline'; continue; }
      const version = `${device.model}/${device.ddfVersion ?? ''}`;
      if (previous && busy(previous)) continue;
      if (previous && previous.version === version && previous.phase !== 'offline' && !force) continue;
      this.jobs.set(device.did, { did: device.did, name: device.name || device.model || device.did, version, phase: 'queued',
        capabilities: 0, read: {}, properties: {}, events: {}, issues: [], completed: 0, total: 0 });
    }
    this.pump();
  }
  pump() {
    if (!this.enabled || this.stopping || this.session.connection !== 'ready') return;
    const generation = this.generation;
    for (const job of this.jobs.values()) {
      if (this.running >= 2) break;
      if (job.phase !== 'queued') continue;
      ++this.running; job.phase = 'ddf';
      const task = this.run(job, generation).catch(error => {
        if (generation !== this.generation) return;
        job.phase = 'error'; job.issues.push({ operation: 'scan', message: error.message });
        this.changed('自动扫描失败', { did: job.did, message: error.message });
      }).finally(() => {
        this.tasks.delete(task);
        if (generation === this.generation) { --this.running; this.discover(); }
      });
      this.tasks.add(task);
    }
  }
  current(generation) { return generation === this.generation && this.enabled && this.session.connection === 'ready'; }
  async run(job, generation) {
    const session = this.session, epoch = session.epoch;
    this.changed('自动同步设备能力', { did: job.did });
    try { await session.syncDdf({ did: job.did }); }
    catch (error) {
      if (!this.current(generation)) return;
      job.issues.push({ operation: 'ddf', message: error.message });
      // An existing local DDF can still be inspected, with an explicit warning.
      if (!session.ddfs.get(job.did)?.entries.length) throw error;
    }
    if (!this.current(generation)) return;
    const document = session.ddfs.get(job.did);
    if (!document || document.parseError) throw new Error(document?.parseError || '车端未提供可用 DDF，未猜测未知 IID');
    const entries = document.entries;
    job.capabilities = entries.length;
    const operations = [
      { name: 'read', phase: 'reading', entries: entries.filter(e => access(e, ['read', 'r'])) },
      { name: 'properties', phase: 'subscribing', entries: entries.filter(e => access(e, ['notify', 'n'])) },
      { name: 'events', phase: 'subscribing', entries: entries.filter(e => e.kind === 'event') },
    ];
    job.total = operations.reduce((n, op) => n + op.entries.length, 0);
    for (const operation of operations) {
      for (const batch of batches([...new Set(operation.entries.map(e => e.iid))])) {
        if (!this.current(generation)) return;
        if (session.devices.get(job.did)?.status !== 1) { job.phase = 'offline'; this.changed('自动扫描等待设备上线', { did: job.did }); return; }
        job.phase = operation.phase;
        const subscription = operation.name !== 'read';
        try {
          // Remember attempted subscriptions too: an unknown ACK may still have applied.
          if (subscription) {
            const key = `${job.did}/${operation.name}`;
            const owned = this.owned.get(key) ?? { did: job.did, events: operation.name === 'events', iids: new Set() };
            batch.forEach(iid => owned.iids.add(iid)); this.owned.set(key, owned);
          }
          const response = await (subscription ? session.subscribe({ did: job.did, iids: batch, events: operation.name === 'events' }) : session.read({ did: job.did, iids: batch }));
          if (!this.current(generation) || epoch !== session.epoch) return;
          const result = response.message?.result;
          const outcomes = Array.isArray(result) ? result : Array.isArray(result?.sub_result) ? result.sub_result : [];
          for (const iid of batch) {
            const outcome = outcomes.find(r => r.iid === iid);
            const code = outcome?.code ?? (typeof result?.code === 'number' ? result.code : undefined);
            job[operation.name][iid] = { status: code === 200 ? 'success' : code === undefined ? 'unknown' : 'error', ...(code === undefined ? {} : { code }), message: outcome?.codeMsg };
          }
        } catch (error) {
          if (!this.current(generation)) return;
          batch.forEach(iid => { job[operation.name][iid] = { status: 'error', message: error.message }; });
          job.issues.push({ operation: operation.name, message: error.message });
        }
        job.completed += batch.length;
        this.changed('自动发现进度', { did: job.did, operation: operation.name, completed: job.completed, total: job.total });
        // Bounded batches; leave room for heartbeats and manual diagnostic requests.
        await new Promise(resolve => setTimeout(resolve, 120));
      }
    }
    if (!this.current(generation)) return;
    const statuses = ['read', 'properties', 'events'].flatMap(key => Object.values(job[key]));
    job.phase = job.issues.length || statuses.some(v => v.status !== 'success') ? 'partial' : 'done';
    this.changed('自动发现完成', { did: job.did, capabilities: job.capabilities,
      read: Object.values(job.read).filter(v => v.status === 'success').length,
      properties: Object.values(job.properties).filter(v => v.status === 'success').length,
      events: Object.values(job.events).filter(v => v.status === 'success').length, phase: job.phase });
  }
  async setEnabled(enabled) {
    this.session.requireReady();
    if (this.stopping) throw new Error('正在停止自动订阅，请稍候');
    if (enabled) {
      this.enabled = true; this.discover({ force: true });
      this.changed('自动发现与订阅已开启'); return this.state();
    }
    this.enabled = false; this.stopping = true; ++this.generation;
    const epoch = this.session.epoch, owned = this.owned;
    this.changed('正在停止自动订阅');
    try {
      await Promise.allSettled([...this.tasks]);
      if (epoch !== this.session.epoch) return this.state();
      this.running = 0;
      for (const job of this.jobs.values()) if (busy(job)) job.phase = 'paused';
      for (const [key, subscription] of owned) {
        for (const batch of batches([...subscription.iids])) {
          if (epoch !== this.session.epoch || this.session.connection !== 'ready') return this.state();
          try {
            const result = await this.session.subscribe({ did: subscription.did, iids: batch, events: subscription.events, unsubscribe: true });
            if (result.business !== 'success') throw new Error('车端未确认取消订阅成功');
            batch.forEach(iid => {
              subscription.iids.delete(iid);
              const job = this.jobs.get(subscription.did), group = subscription.events ? 'events' : 'properties';
              if (job?.[group][iid]) job[group][iid] = { status: 'paused' };
            });
          } catch (error) { this.changed('自动订阅取消未确认', { did: subscription.did, message: error.message }); }
        }
        if (!subscription.iids.size) owned.delete(key);
      }
      this.changed('自动发现已暂停', { remainingSubscriptions: [...owned.values()].reduce((n, s) => n + s.iids.size, 0) });
    } finally { if (epoch === this.session.epoch) this.stopping = false; }
    return this.state();
  }
}
