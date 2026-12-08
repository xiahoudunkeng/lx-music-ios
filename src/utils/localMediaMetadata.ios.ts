import { NativeModules } from 'react-native'
import { extname, readDir, readFile, existsFile, writeFile } from './fs'
import type { MusicMetadata, MusicMetadataFull } from 'react-native-local-media-metadata'
export type { MusicMetadata, MusicMetadataFull } from 'react-native-local-media-metadata'

interface MediaMetadata { readMetadata: (path: string) => Promise<MusicMetadataFull | null> }
export const readMetadata = async(path: string): Promise<MusicMetadataFull | null> => (NativeModules.IOSMediaMetadata as MediaMetadata).readMetadata(path)
export const scanAudioFiles = async(dirPath: string) => (await readDir(dirPath)).filter(file => file.mimeType.startsWith('audio/'))
const lyricPath = (path: string) => path.slice(0, path.length - extname(path).length) + 'lrc'
export const readLyric = async(path: string, isReadLrcFile = true): Promise<string> => {
  const file = lyricPath(path)
  return isReadLrcFile && await existsFile(file) ? readFile(file) : ''
}
export const writeLyric = async(path: string, lyric: string): Promise<void> => writeFile(lyricPath(path), lyric)
export const readPic = async(_path: string): Promise<string> => ''
export const writeMetadata = async(_path: string, _metadata: MusicMetadata, _overwrite = false): Promise<void> => {
  throw new Error('此 iOS 适配版暂不支持修改音频文件标签')
}
export const writePic = async(_path: string, _pic: string): Promise<void> => {
  throw new Error('此 iOS 适配版暂不支持写入音频封面')
}
