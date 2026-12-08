const fs = require('node:fs')
const path = require('node:path')

// This pinned Android-focused fork declares these iOS methods as promises but
// never resolves them. Awaiting an update would stall all later metadata updates.
const file = path.resolve(__dirname, '../../node_modules/react-native-track-player/ios/RNTrackPlayer/RNTrackPlayer.swift')
let source = fs.readFileSync(file, 'utf8')
for (const [before, after] of [
  [
    '        Metadata.update(for: player, with: metadata)\n    }\n\n    // MARK: - QueuedAudioPlayer Event Handlers',
    '        Metadata.update(for: player, with: metadata)\n        resolve(NSNull())\n    }\n\n    // MARK: - QueuedAudioPlayer Event Handlers',
  ],
  [
    '        player.nowPlayingInfoController.clear()\n    }',
    '        player.nowPlayingInfoController.clear()\n        resolve(NSNull())\n    }',
  ],
]) {
  if (source.includes(after)) continue
  if (!source.includes(before)) throw new Error('TrackPlayer iOS implementation changed; review the promise completion patch')
  source = source.replace(before, after)
}
fs.writeFileSync(file, source)
console.log('Applied TrackPlayer iOS promise completion fixes')
