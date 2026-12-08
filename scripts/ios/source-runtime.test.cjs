const assert = require('node:assert/strict')
const { test } = require('node:test')
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')
const crypto = require('node:crypto')
const root = path.resolve(__dirname, '../..')
const iosPreload = fs.readFileSync(path.join(root, 'ios/LXMusicNative/Resources/user-api-preload.js'), 'utf8')
const tick = () => new Promise(resolve => setImmediate(resolve))

function runtime(script) {
  const actions = []
  const timers = []
  const key = 'test-runtime-key'
  const context = vm.createContext({})
  context.__host = {
    call: (token, action, data) => { if (token === key) actions.push({ action, data: JSON.parse(data) }) },
    timer: (id, delay) => timers.push({ id, delay }),
    b64: text => Buffer.from(text).toString('base64'),
    bytes: text => JSON.stringify(Array.from(Buffer.from(text, 'base64'))),
    md5: text => crypto.createHash('md5').update(decodeURIComponent(text)).digest('hex'),
    aes: (text, key, iv, mode) => {
      const cipher = crypto.createCipheriv(mode === 'AES' ? 'aes-128-ecb' : 'aes-128-cbc', Buffer.from(key, 'base64'), iv ? Buffer.from(iv, 'base64') : null)
      return Buffer.concat([cipher.update(Buffer.from(text, 'base64')), cipher.final()]).toString('base64')
    },
    rsa: (text, key) => crypto.publicEncrypt({ key: '-----BEGIN PUBLIC KEY-----\n' + key + '\n-----END PUBLIC KEY-----', padding: crypto.constants.RSA_NO_PADDING }, Buffer.from(text, 'base64')).toString('base64'),
  }
  vm.runInContext(`(function(host) {
    globalThis.__lx_native_call__ = (...args) => host.call(...args)
    globalThis.__lx_native_call__set_timeout = (...args) => host.timer(...args)
    globalThis.__lx_native_call__utils_str2b64 = text => host.b64(text)
    globalThis.__lx_native_call__utils_b642buf = text => host.bytes(text)
    globalThis.__lx_native_call__utils_str2md5 = text => host.md5(text)
    globalThis.__lx_native_call__utils_aes_encrypt = (...args) => host.aes(...args)
    globalThis.__lx_native_call__utils_rsa_encrypt = (...args) => host.rsa(...args)
    globalThis.console = { log() {}, info() {}, warn() {}, error() {} }
  })(globalThis.__host); delete globalThis.__host`, context)
  vm.runInContext(iosPreload, context, { timeout: 2000 })
  context.lx_setup(key, 'fixture', 'Test source', 'test', '1', 'test', '', script)
  vm.runInContext(script, context, { timeout: 2000 })
  return {
    actions,
    timers,
    run: code => vm.runInContext(code, context, { timeout: 2000 }),
    call: (action, data) => context.__lx_native__(key, action, JSON.stringify(data)),
    invalidCall: () => context.__lx_native__('wrong-key', 'request', '{}'),
  }
}
const init = 'lx.send(lx.EVENT_NAMES.inited, { sources: { kw: { type: \'music\', actions: [\'musicUrl\', \'unknown\'], qualitys: [\'128k\', \'unknown\'] } } });'

test('iOS and Android use the same source protocol preload', () => {
  assert.equal(iosPreload, fs.readFileSync(path.join(root, 'android/app/src/main/assets/script/user-api-preload.js'), 'utf8'))
})
test('source initialization filters capabilities and preserves script metadata', async() => {
  const env = runtime(init)
  await tick()
  assert.equal(env.actions[0].action, 'init')
  assert.equal(env.actions[0].data.status, true)
  assert.deepEqual(env.actions[0].data.info.sources.kw, { type: 'music', actions: ['musicUrl'], qualitys: ['128k'] })
  assert.equal(env.run('lx.currentScriptInfo.name'), 'Test source')
})
test('music URL requests round-trip and reject non-http URLs', async() => {
  const env = runtime(init + 'lx.on(lx.EVENT_NAMES.request, async ({info}) => info.url);')
  env.call('request', { requestKey: 'ok', data: { source: 'kw', action: 'musicUrl', info: { type: '128k', url: 'https://example.invalid/test.mp3' } } })
  env.call('request', { requestKey: 'bad', data: { source: 'kw', action: 'musicUrl', info: { type: '128k', url: 'file:///private/data' } } })
  await tick()
  const responses = env.actions.filter(item => item.action === 'response').map(item => item.data)
  assert.equal(responses.find(item => item.requestKey === 'ok').result.data.url, 'https://example.invalid/test.mp3')
  assert.equal(responses.find(item => item.requestKey === 'bad').status, false)
})
test('HTTP callbacks and cancellation use the existing request protocol', async() => {
  const env = runtime(init + `lx.on(lx.EVENT_NAMES.request, ({info}) => new Promise((resolve, reject) => {
    const cancel = lx.request('https://example.invalid/api', {method:'get'}, (error, response) => error ? reject(error) : resolve(response.body.url));
    if (info.cancel) cancel();
  }));`)
  env.call('request', { requestKey: 'track', data: { source: 'kw', action: 'musicUrl', info: { type: '128k' } } })
  const request = env.actions.find(item => item.action === 'request').data
  assert.equal(request.options.method, 'get')
  env.call('response', { requestKey: request.requestKey, error: null, response: { statusCode: 200, headers: {}, body: { url: 'https://example.invalid/audio.mp3' } } })
  await tick()
  assert.equal(env.actions.find(item => item.action === 'response').data.status, true)
  env.call('request', { requestKey: 'cancelled', data: { source: 'kw', action: 'musicUrl', info: { type: '128k', cancel: true } } })
  assert.ok(env.actions.some(item => item.action === 'cancelRequest'))
})
test('timers complete source promises and cleared timers are ignored', async() => {
  const env = runtime(init + `lx.on(lx.EVENT_NAMES.request, () => new Promise(resolve => {
    const cancelled = setTimeout(() => resolve('https://example.invalid/wrong.mp3'), 1);
    clearTimeout(cancelled);
    setTimeout(() => resolve('https://example.invalid/right.mp3'), 12);
  }));`)
  env.call('request', { requestKey: 'timer', data: { source: 'kw', action: 'musicUrl', info: { type: '128k' } } })
  for (const timer of env.timers) env.call('__set_timeout__', timer.id)
  await tick()
  assert.equal(env.actions.find(item => item.action === 'response').data.result.data.url, 'https://example.invalid/right.mp3')
})
test('source environment has no React Native bridge and requires the runtime token', () => {
  const env = runtime(init)
  assert.equal(env.run('typeof NativeModules'), 'undefined')
  assert.equal(env.invalidCall(), 'Invalid key')
  assert.equal(env.run('Object.isFrozen(lx)'), true)
  assert.throws(() => env.run('Function("return 1")()'), /Dynamic code execution/)
})
test('source crypto helpers retain UTF-8 md5 and AES wire formats', () => {
  const env = runtime(init)
  assert.equal(env.run('lx.utils.crypto.md5("洛雪 + iOS")'), crypto.createHash('md5').update('洛雪 + iOS').digest('hex'))
  const encrypted = env.run('lx.utils.buffer.bufToString(lx.utils.crypto.aesEncrypt("hello", "aes-128-cbc", "0123456789abcdef", "abcdef0123456789"), "hex")')
  const cipher = crypto.createCipheriv('aes-128-cbc', Buffer.from('0123456789abcdef'), Buffer.from('abcdef0123456789'))
  assert.equal(encrypted, Buffer.concat([cipher.update('hello'), cipher.final()]).toString('hex'))
})
