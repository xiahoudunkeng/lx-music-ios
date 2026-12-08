import RNFS from 'react-native-fs'

export const getAppCacheSize = async(): Promise<number> => {
  const sizeOf = async(path: string): Promise<number> => {
    if (!await RNFS.exists(path)) return 0
    const entries = await RNFS.readDir(path)
    const sizes = await Promise.all(entries.map(async entry => entry.isDirectory() ? sizeOf(entry.path) : Number(entry.size)))
    return sizes.reduce((total, size) => total + size, 0)
  }
  return sizeOf(RNFS.CachesDirectoryPath)
}
export const clearAppCache = async(): Promise<void> => {
  // Limit this operation to disposable files; Documents contains settings and user sources.
  for (const item of await RNFS.readDir(RNFS.CachesDirectoryPath)) await RNFS.unlink(item.path)
}
