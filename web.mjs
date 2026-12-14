import {readFileSync} from 'node:fs'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
const {build} = await import(pathToFileURL(process.env.SDK + '/js/src/patch.ts'))
const [stock, expected, version, converter, ...mods] = process.argv.slice(2)
const file = path => ({path, data: Uint8Array.from(readFileSync(path))})
const [out] = await build(file(stock), mods.map(file), version, false, undefined, null, converter || null)
assert.deepEqual(out.syx, file(expected).data)
console.log('Web engine matches CLI', version)
