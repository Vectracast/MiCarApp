import { randomUUID } from 'node:crypto';

export const sentryTypes = Object.freeze([
  'auth.request', 'auth.response', 'capability.sync.request', 'capability.sync.response',
  'stream.check.request', 'stream.check.response', 'stream.open.request', 'stream.open.config',
  'stream.open.ack', 'stream.close', 'vehicle.signal.request', 'vehicle.signal.response',
]);
export function sentryMessage(type, payload, { senderDeviceId, receiverDeviceId, requestId = randomUUID(), timestamp = Date.now() }) {
  if (!sentryTypes.includes(type)) throw new TypeError(`Unknown Sentry type: ${type}`);
  if (!senderDeviceId || !receiverDeviceId) throw new TypeError('Sender/receiver device IDs required');
  return { type, version: '1.0', requestId, timestamp, sender: { deviceId: senderDeviceId }, receiver: { deviceId: receiverDeviceId }, payload };
}
export const sentryCapabilities = () => ({ collaboration_types: ['sentry_view'], layout_types: ['grid_2x2'] });
export function sentryOpen(cameraIds) {
  if (cameraIds.length > 4) throw new RangeError('At most four camera IDs');
  return { layout: { type: 'grid_2x2', streams: cameraIds.map((camera_id, i) => ({ component_index: i + 1, camera_id,
    position: { x: (i % 2) * 0.5, y: Math.floor(i / 2) * 0.5, width: 0.5, height: 0.5 } })) },
  framerate: 15, codec: 'video/hevc', video_width: 1280, video_height: 736 };
}
export function decodeSentryPsk(base64) {
  const key = Buffer.from(base64, 'base64');
  if (key.length !== 32) throw new Error('Sentry session_psk must contain 32 bytes');
  return key;
}
