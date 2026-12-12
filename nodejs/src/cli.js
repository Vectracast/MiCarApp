import { readFileSync } from 'node:fs';
import { discover } from './discovery.js';
import { decode, proxyName, FrameDecoder } from './codec.js';

try {
  const [command, ...args] = process.argv.slice(2);
  if (command === 'discover') {
    console.log(JSON.stringify(await discover({ timeout: Number(args[0] ?? 5000) }), null, 2));
  } else if (command === 'decode') {
    const framed = args.includes('--framed'), positional = args.filter(a => a !== '--framed');
    const [path, type = proxyName] = positional;
    if (!path) throw new Error('decode FILE [FULL_PROTO_TYPE] [--framed]');
    const input = readFileSync(path);
    const decoder = new FrameDecoder();
    const bodies = framed ? decoder.push(input) : [input];
    if (framed) decoder.finish();
    for (const body of bodies) console.log(JSON.stringify(decode(type, body, { json: true })));
  } else throw new Error('Usage: node src/cli.js discover [milliseconds] | decode FILE [FULL_PROTO_TYPE] [--framed]');
} catch (error) { console.error(error.message); process.exitCode = 1; }
