#!/usr/bin/env node
import { cp, mkdir, readFile, writeFile } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const [destination] = process.argv.slice(2);
if (!destination) throw Error('Usage: pluto-site NEW_DIRECTORY');
const out = resolve(destination);
const kit = fileURLToPath(new URL('./browser/', import.meta.resolve('@julialang/juliaw/package.json')));
const root = new URL('../', import.meta.url);
await mkdir(out);
await cp(kit, out, { recursive: true });
await cp(new URL('browser/', root), out, { recursive: true });
for (const file of ['LICENSE.md', 'NOTICE.md']) {
  await cp(new URL(file, root), join(out, file));
  await cp(join(kit, '..', file), join(out, 'KIT-' + file));
}
await cp(new URL('licenses/', root), join(out, 'licenses'), { recursive: true });
const catalogue = await readFile(new URL('distributions/catalogue.json', root), 'utf8');
await writeFile(join(out, 'src/catalogue.mjs'), 'export const catalogue = ' + catalogue.trim() + ';\n');
