import multicastDns from 'multicast-dns';

export function discover({ timeout = 5000, interface: iface } = {}) {
  return new Promise((resolve, reject) => {
    const mdns = multicastDns({ ...(iface ? { interface: iface } : {}) });
    const records = new Map();
    let finished = false;
    const interval = setInterval(query, 1000);
    const timer = setTimeout(() => done(), timeout);
    function done(error) {
      if (finished) return; finished = true;
      clearInterval(interval); clearTimeout(timer);
      mdns.destroy();
      if (error) reject(error); else resolve(services());
    }
    function query() { mdns.query({ questions: [{ name: '_mis._tcp.local', type: 'PTR' }] }); }
    function services() {
      const rows = [...records.values()];
      return rows.filter(r => r.type === 'PTR' && r.name.toLowerCase() === '_mis._tcp.local').map(ptr => {
        const srv = rows.find(r => r.type === 'SRV' && r.name.toLowerCase() === ptr.data.toLowerCase());
        const txt = rows.find(r => r.type === 'TXT' && r.name.toLowerCase() === ptr.data.toLowerCase());
        const addresses = rows.filter(r => ['A', 'AAAA'].includes(r.type) && r.name.toLowerCase() === srv?.data.target.toLowerCase()).map(r => r.data);
        const data = {};
        for (const part of txt?.data ?? []) {
          const s = part.toString('utf8'), i = s.indexOf('=');
          data[i < 0 ? s : s.slice(0, i)] = i < 0 ? '' : s.slice(i + 1);
        }
        return { instance: ptr.data, target: srv?.data.target, advertisedPort: srv?.data.port,
          proxyPort: 46666, addresses, txt: data, validMisAdvertisement: Boolean(data.dev_id && data.dev_name) };
      });
    }
    mdns.on('response', packet => {
      for (const r of [...packet.answers ?? [], ...packet.additionals ?? []]) {
        const key = `${r.name.toLowerCase()}/${r.type}/${r.type === 'A' || r.type === 'AAAA' ? r.data : ''}`;
        if (r.ttl === 0) records.delete(key); else records.set(key, r);
        if (r.type === 'PTR' && r.name.toLowerCase() === '_mis._tcp.local') {
          mdns.query({ questions: [{ name: r.data, type: 'SRV' }, { name: r.data, type: 'TXT' }] });
        }
        if (r.type === 'SRV') mdns.query({ questions: [{ name: r.data.target, type: 'A' }, { name: r.data.target, type: 'AAAA' }] });
      }
    });
    mdns.on('error', done);
    query();
  });
}
