import TrackPlayer from 'react-native-track-player'
import { Image, NativeModules } from 'react-native'
export * from 'react-native-track-player'

type Metadata = Parameters<typeof TrackPlayer.updateNowPlayingMetadata>[0]
interface IOSPlayer {
  updateNowPlayingMetadata: (metadata: Metadata) => Promise<void>
}
const native = NativeModules.TrackPlayerModule as IOSPlayer
const updateMetadata = async(metadata: Metadata): Promise<void> => {
  await native.updateNowPlayingMetadata({
    ...metadata,
    artwork: typeof metadata.artwork === 'number' ? Image.resolveAssetSource(metadata.artwork).uri : metadata.artwork,
  })
}
export default {
  ...TrackPlayer,
  // The Android fork adds a playing argument that is absent from the iOS bridge.
  updateNowPlayingMetadata: async(metadata: Metadata, _playing?: boolean) => updateMetadata(metadata),
  updateNowPlayingTitles: async(titles: Parameters<typeof TrackPlayer.updateNowPlayingTitles>[0]) => updateMetadata(titles),
  // Persistent ExoPlayer caching is Android-only in the upstream player fork.
  isCached: async(_url: string) => false,
  getCacheSize: async() => 0,
  clearCache: async() => {},
}
