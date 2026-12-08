const fs = require('node:fs')
const path = require('node:path')
const { spawnSync } = require('node:child_process')

const root = path.resolve(__dirname, '../..')
const output = path.join(root, 'build/ios')
fs.mkdirSync(output, { recursive: true })
const result = spawnSync(process.execPath, [
  require.resolve('react-native/cli.js'), 'bundle',
  '--platform', 'ios', '--dev', 'false', '--entry-file', 'index.js',
  '--bundle-output', path.join(output, 'main.jsbundle'),
  '--assets-dest', path.join(output, 'assets'), '--max-workers', '2',
], { cwd: root, stdio: 'inherit' })
if (result.error) throw result.error
process.exitCode = result.status ?? 1
