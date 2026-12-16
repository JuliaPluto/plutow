import { kitFiles } from './src/kit-files.mjs';
export { catalogue } from './src/catalogue.mjs';

export const defaultDistribution = 'pluto-welcome';
export const defaultMirror = 'https://wasm-dist.julialang.workers.dev/';
export const mirrors = [defaultMirror];
export const shellRevision = 'pluto-0.1.0-2';
export const shell = ['', 'pluto.js', ...kitFiles];
