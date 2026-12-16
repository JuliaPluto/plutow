import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { mkdtemp, readFile, rm } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { validateDescriptor } from '@julialang/juliaw/descriptor';

const json = async file => JSON.parse(await readFile(file));
const digest = data => createHash('sha256').update(data).digest('hex');
const notices = ['LICENSE.md', 'NOTICE.md', 'licenses/sources.txt', 'licenses/editor.txt', 'licenses/plots.txt', 'licenses/assets.json'];
const localFiles = ['index.html', 'startup.css', 'startup.mjs'];
const assets = await json('licenses/assets.json');
const catalogue = await json('distributions/catalogue.json');
const approved = await json('distributions/release-candidates.json');
assert.deepEqual(Object.keys(catalogue).sort(), ['pluto-plants', 'pluto-welcome']);
const dir = await mkdtemp(join(tmpdir(), 'site-'));
try {
  const site = join(dir, 'site');
  execFileSync(process.execPath, ['tools/site.mjs', site]);
  for (const file of notices) {
    assert.deepEqual(await readFile(join(site, file)), await readFile(file));
  }
  for (const [file, installed] of [['LICENSE.md', 'KIT-LICENSE.md'], ['NOTICE.md', 'KIT-NOTICE.md'], ['browser/host/LICENSE.md', 'host/LICENSE.md']]) {
    const source = new URL(file, import.meta.resolve('@julialang/juliaw/package.json'));
    assert.deepEqual(await readFile(join(site, installed)), await readFile(source));
  }
  const { descriptorKey, objectKey } = await import(join(site, 'src/edge-layout.mjs'));
  const { selection, shellURLs } = await import(join(site, 'src/site.mjs'));
  for (const url of shellURLs('https://example.org/demo/').slice(1)) await readFile(join(site, new URL(url).pathname.slice('/demo/'.length)));
  for (const [name, { pin, status }] of Object.entries(catalogue)) {
    const path = 'distributions/' + name + '/';
    assert.equal(status, 'available');
    assert.equal(selection({ distribution: name }).pin.sha256, pin.sha256);
    assert.deepEqual(pin, approved[name]);
    assert.deepEqual(pin, await json(path + 'pin.json'));
    assert.equal(pin.url, descriptorKey({ name, ...pin }));
    const bytes = await readFile(path + 'distribution.json');
    assert.equal(bytes.length, pin.size);
    assert.equal(digest(bytes), pin.sha256);
    const d = validateDescriptor(JSON.parse(bytes));
    assert.equal(d.producer.source, digest(await readFile(path + 'source.json')));
    assert.equal(d.name, name);
    assert.equal(d.version, pin.version);
    assert.equal(d.launch.home.seed, '/depot');
    assert.equal(d.launch.env.PLUTO_PORT, String(d.features.server.port));
    assert.equal(d.launch.env.PLUTO_NOTEBOOK, '/home/web/' + (name === 'pluto-plants' ? 'Plant growth.jl' : 'Welcome.jl'));
    for (const f of d.files) {
      objectKey(f);
      if (['index.html', 'startup.css', 'startup.mjs'].includes(f.path)) assert.equal(f.sha256, digest(await readFile('frontend/' + f.path)));
    }
    console.log(name, d.files.length, d.totalBytes, pin.sha256);
  }
} finally { await rm(dir, { recursive: true, force: true }); }
