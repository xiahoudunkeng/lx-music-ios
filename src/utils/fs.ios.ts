import RNFS from 'react-native-fs'
import { NativeModules } from 'react-native'
import { gzip, ungzip } from 'pako'
import { Buffer } from '@craftzdog/react-native-buffer'
import type { FileType, OpenDocumentOptions, Encoding, HashAlgorithm } from 'react-native-file-system'
export type { FileType } from 'react-native-file-system'

export const extname = (name: string) => name.lastIndexOf('.') > 0 ? name.substring(name.lastIndexOf('.') + 1) : ''
export const temporaryDirectoryPath = RNFS.CachesDirectoryPath
export const externalStorageDirectoryPath = RNFS.DocumentDirectoryPath
export const privateStorageDirectoryPath = RNFS.DocumentDirectoryPath
const localPath = (path: string) => path.startsWith('file://') ? decodeURI(path.slice(7)) : path
const mimeType = (name: string) => {
  const ext = extname(name).toLowerCase()
  if (['mp3', 'm4a', 'aac', 'wav', 'flac', 'ogg', 'aiff', 'alac'].includes(ext)) return 'audio/' + ext
  return 'application/octet-stream'
}
const toFile = (item: RNFS.StatResult | RNFS.ReadDirItem): FileType => ({
  name: item.name ?? item.path.split('/').pop() ?? '',
  path: item.path,
  isDirectory: item.isDirectory(),
  isFile: item.isFile(),
  lastModified: item.mtime instanceof Date ? item.mtime.getTime() : Number(item.mtime ?? 0),
  canRead: true,
  data: item.path,
  mimeType: mimeType(item.path),
  size: Number(item.size),
})
export const getExternalStoragePaths = async(_isRemovable?: boolean) => [privateStorageDirectoryPath]
// Directory browsing is confined to the app's Documents folder in this first port.
export const selectManagedFolder = async(_isPersist = false) => stat(privateStorageDirectoryPath)
export const getManagedFolders = async() => [privateStorageDirectoryPath]
export const getPersistedUriList = getManagedFolders
export const removeManagedFolder = async(_path: string) => {}
interface FilePicker { openDocument: (options: OpenDocumentOptions) => Promise<FileType | null> }
export const selectFile = async(options: OpenDocumentOptions): Promise<FileType> => {
  const result = await (NativeModules.IOSFilePicker as FilePicker).openDocument(options)
  // Keep the existing public type; callers already handle cancellation with a falsy check.
  return result!
}
export const readDir = async(path: string) => (await RNFS.readDir(localPath(path))).map(toFile)
export const unlink = async(path: string) => { if (await RNFS.exists(localPath(path))) await RNFS.unlink(localPath(path)) }
export const stat = async(path: string) => toFile(await RNFS.stat(localPath(path)))
export const mkdir = async(path: string) => { await RNFS.mkdir(localPath(path)); return stat(path) }
export const hash = async(path: string, algorithm: HashAlgorithm) => RNFS.hash(localPath(path), algorithm)
export const readFile = async(path: string, encoding: Encoding = 'utf8') => RNFS.readFile(localPath(path), encoding)
export const writeFile = async(path: string, data: string, encoding: Encoding = 'utf8') => RNFS.writeFile(localPath(path), data, encoding)
export const appendFile = async(path: string, data: string, encoding: Encoding = 'utf8') => RNFS.appendFile(localPath(path), data, encoding)
export const existsFile = async(path: string) => RNFS.exists(localPath(path))
export const moveFile = async(from: string, to: string) => { await RNFS.moveFile(localPath(from), localPath(to)); return true }
export const rename = async(path: string, name: string) => moveFile(path, path.slice(0, path.lastIndexOf('/') + 1) + name)
export const gzipString = async(data: string, encoding: Encoding = 'utf8') => Buffer.from(gzip(Buffer.from(data, encoding))).toString('base64')
export const unGzipString = async(data: string, encoding: Encoding = 'utf8') => Buffer.from(ungzip(Buffer.from(data, 'base64'))).toString(encoding)
export const gzipFile = async(from: string, to: string) => writeFile(to, await gzipString(await readFile(from, 'base64'), 'base64'), 'base64')
export const unGzipFile = async(from: string, to: string) => writeFile(to, await unGzipString(await readFile(from, 'base64'), 'base64'), 'base64')
export const downloadFile = (url: string, path: string, options: Omit<RNFS.DownloadFileOptions, 'fromUrl' | 'toFile'> = {}) => RNFS.downloadFile({ fromUrl: url, toFile: localPath(path), ...options })
export const stopDownload = (jobId: number) => { RNFS.stopDownload(jobId) }
