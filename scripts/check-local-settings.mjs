import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const localPath = fileURLToPath(new URL('../.env.local', import.meta.url));
const values = {};
try {
  for (const line of readFileSync(localPath, 'utf8').split(/\r?\n/)) {
    const match = line.match(/^\s*(?:export\s+)?([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$/);
    if (!match) continue;
    let value = match[2];
    if ((value.startsWith('"') && value.endsWith('"')) ||
        (value.startsWith("'") && value.endsWith("'"))) {
      value = value.slice(1, -1);
    } else {
      value = value.replace(/\s+#.*$/, '').trim();
    }
    values[match[1]] = value;
  }
} catch (error) {
  if (error.code !== 'ENOENT') {
    console.error('Unable to read .env.local. Check the file permissions.');
    process.exit(1);
  }
}

const url = process.env.VITE_SUPABASE_URL || values.VITE_SUPABASE_URL;
const key = process.env.VITE_SUPABASE_ANON_KEY || values.VITE_SUPABASE_ANON_KEY;
const missing = ['VITE_SUPABASE_URL', 'VITE_SUPABASE_ANON_KEY'].filter(
  (name) => !(process.env[name] || values[name]),
);
if (missing.length) {
  console.error(`Setup required: set ${missing.join(' and ')} in .env.local.`);
  process.exit(1);
}

try {
  const parsed = new URL(url);
  const loopback = ['localhost', '127.0.0.1', '[::1]'].includes(parsed.hostname);
  if (parsed.protocol !== 'https:' && !(loopback && parsed.protocol === 'http:')) {
    throw new Error('protocol');
  }
  if (parsed.username || parsed.password || parsed.search || parsed.hash ||
      !['', '/'].includes(parsed.pathname)) throw new Error('base-url');
} catch {
  console.error('VITE_SUPABASE_URL must be the HTTPS project URL, or a local loopback Supabase URL.');
  process.exit(1);
}

let publicKey = key.startsWith('sb_publishable_') && key.length > 'sb_publishable_'.length;
if (!publicKey && key.split('.').length === 3) {
  try {
    publicKey = JSON.parse(Buffer.from(key.split('.')[1], 'base64url').toString()).role === 'anon';
  } catch { /* An invalid JWT is not a usable legacy public key. */ }
}
if (!publicKey) {
  console.error('Use a public publishable key or a legacy anon key in VITE_SUPABASE_ANON_KEY.');
  console.error('A secret or service_role key must not be placed in this browser application.');
  process.exit(1);
}

console.log('Local frontend settings are present. Backend connectivity has not been tested.');
