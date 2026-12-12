const text = (v, name) => { if (typeof v !== 'string' || !v) throw new TypeError(`${name} must be nonempty`); return v; };
const iidText = iid => { if (!/^\d+\.\d+\.\d+$/.test(iid)) throw new TypeError('IID must have module.service.member form'); return iid; };
const header = (id, method) => { if (!Number.isInteger(id)) throw new TypeError('id must be integer'); return { id, method }; };
const value = v => Buffer.isBuffer(v) || v instanceof Uint8Array ? Buffer.from(v).toString('base64') : v;

export const spec = {
  get(id, did, iids) {
    text(did, 'did');
    return { ...header(id, 'get_properties_v3'), params: iids.map(iid => ({ did, iid: iidText(iid) })) };
  },
  set(id, did, properties) {
    text(did, 'did');
    return { ...header(id, 'set_properties_v3'), params: properties.map(p => {
      if (!Object.hasOwn(p, 'value') || p.value === undefined) throw new TypeError('Missing property value');
      return { did, iid: iidText(p.iid), value: value(p.value) };
    }) };
  },
  action(id, did, iid, inputs = []) {
    return { ...header(id, 'action_v3'), params: { did: text(did, 'did'), iid: iidText(iid), in: inputs.map(v => ({ value: value(v) })) } };
  },
  subscribe(id, did, iids = ['255.255.255'], { events = false, unsubscribe = false } = {}) {
    const method = `${unsubscribe ? 'unsubscribe' : 'subscribe'}_${events ? 'events' : 'properties'}_v3`;
    return { ...header(id, method), params: { did: text(did, 'did'), iid: iids.map(iidText) } };
  },
};

// Mirrors the SDK V2 wrappers; these topic strings are MIS routing metadata.
export const specV2 = {
  get(id, did, siid, piid) {
    return { topic: 'local/appMsg/get', spec_v2: { type: 'iot', params: { ...header(id, 'get_properties'), did, siid, piid } } };
  },
  set(id, did, properties) {
    return { topic: 'local/appMsg/rpcReq', spec_v2: { type: 'iot', params: { did, RPC: {
      ...header(id, 'set_properties'), params: properties.map(p => ({ did, ...p, value: value(p.value) })),
    } } } };
  },
  action(id, did, siid, aiid, inputs = []) {
    return { topic: 'local/appMsg/rpcReq', spec_v2: { type: 'iot', params: { did, RPC: {
      ...header(id, 'action'), params: { did, siid, aiid, in: inputs.map(p => ({ piid: p.piid, value: value(p.value) })) },
    } } } };
  },
  subscribe(did, iid, { events = false, unsubscribe = false, timeout = 5000 } = {}) {
    return { method: `${unsubscribe ? 'unsubscribe' : 'subscribe'}_${events ? 'events' : 'properties'}`,
      topic: `local/appMsg/notify/iot/${did}/${events ? 'event' : 'property'}/${iid}`, timeout };
  },
};
