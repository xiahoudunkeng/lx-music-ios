const assert = require('node:assert/strict')
const { test } = require('node:test')
const fs = require('node:fs')
const path = require('node:path')
const Module = require('node:module')
const ts = require('typescript')
const { gunzipSync, gzipSync } = require('node:zlib')
const root = path.resolve(__dirname, '../..')

function load(relative, mocks) {
  const filename = path.join(root, relative)
  const source = fs.readFileSync(filename, 'utf8')
  const { outputText } = ts.transpileModule(source, { compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2020, esModuleInterop: true } })
  const loaded = new Module(filename, module)
  loaded.filename = filename
  loaded.paths = Module._nodeModulePaths(path.dirname(filename))
  const requireOriginal = loaded.require.bind(loaded)
  loaded.require = name => Object.hasOwn(mocks, name) ? mocks[name] : requireOriginal(name)
  loaded._compile(outputText, filename)
  return loaded.exports
}

test('iOS gzip files preserve binary data and interoperate with standard gzip', async() => {
  const files = new Map()
  const rnfs = {
    CachesDirectoryPath: '/sandbox/Cache',
    DocumentDirectoryPath: '/sandbox/Documents',
    readFile: async(name) => files.get(name),
    writeFile: async(name, data) => { files.set(name, data) },
  }
  const api = load('src/utils/fs.ios.ts', { 'react-native-fs': rnfs, 'react-native': { NativeModules: {} } })
  const binary = Buffer.from([0, 255, 127, 128, 10, 0, 222])
  files.set('/source', binary.toString('base64'))
  await api.gzipFile('/source', '/packed')
  assert.deepEqual(gunzipSync(Buffer.from(files.get('/packed'), 'base64')), binary)
  files.set('/standard', gzipSync(binary).toString('base64'))
  await api.unGzipFile('/standard', '/restored')
  assert.equal(files.get('/restored'), binary.toString('base64'))
  const text = '洛雪 iPhone 🎵'
  assert.equal(await api.unGzipString(await api.gzipString(text)), text)
})
test('iOS cache clearing only removes entries in Caches', async() => {
  const removed = []
  const api = load('src/utils/nativeModules/cache.ios.ts', {
    'react-native-fs': {
      CachesDirectoryPath: '/sandbox/Cache',
      readDir: async() => [{ path: '/sandbox/Cache/image', size: 17, isDirectory: () => false }],
      exists: async() => true,
      unlink: async(name) => { removed.push(name) },
    },
  })
  assert.equal(await api.getAppCacheSize(), 17)
  await api.clearAppCache()
  assert.deepEqual(removed, ['/sandbox/Cache/image'])
})
test('iOS metadata calls omit the Android-only playing argument', async() => {
  const calls = []
  const api = load('src/plugins/player/native.ios.ts', {
    'react-native-track-player': { play: async() => {} },
    'react-native': {
      NativeModules: { TrackPlayerModule: { updateNowPlayingMetadata: async(...args) => { calls.push(args) } } },
      Image: { resolveAssetSource: () => ({ uri: 'file:///bundle/art.png' }) },
    },
  }).default
  await api.updateNowPlayingMetadata({ title: 'Test', artwork: 1 }, true)
  assert.equal(calls[0].length, 1)
  assert.deepEqual(calls[0][0], { title: 'Test', artwork: 'file:///bundle/art.png' })
  await api.updateNowPlayingTitles({ title: 'Lyric' })
  assert.equal(calls[1].length, 1)
  assert.equal(await api.isCached('https://example.invalid/a.mp3'), false)
  assert.equal(await api.getCacheSize(), 0)
  await api.clearCache()
})
test('iOS file selection propagates cancellation without reading an Android module', async() => {
  const api = load('src/utils/fs.ios.ts', {
    'react-native-fs': { CachesDirectoryPath: '/cache', DocumentDirectoryPath: '/docs' },
    'react-native': { NativeModules: { IOSFilePicker: { openDocument: async() => null } } },
  })
  assert.equal(await api.selectFile({ extTypes: ['js'] }), null)
  assert.deepEqual(await api.getExternalStoragePaths(), ['/docs'])
})

test('iOS language variants map to the app locale identifiers', async() => {
  let locale = 'zh-Hans-CN'
  const api = load('src/utils/nativeModules/utils.ios.ts', {
    'react-native': { NativeModules: { IOSUtils: { getSystemLocales: async() => locale } } },
  })
  assert.equal(await api.getSystemLocales(), 'zh_cn')
  locale = 'zh-Hant-HK'
  assert.equal(await api.getSystemLocales(), 'zh_tw')
  locale = 'en-GB'
  assert.equal(await api.getSystemLocales(), 'en_us')
})
