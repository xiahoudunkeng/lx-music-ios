import { AppState, Dimensions, NativeModules, PixelRatio, Share } from 'react-native'

interface IOSUtils {
  getWIFIIPV4Address: () => Promise<string>
  getDeviceName: () => Promise<string>
  getSystemLocales: () => Promise<string>
  setIdleTimerDisabled: (disabled: boolean) => void
}
const utils = NativeModules.IOSUtils as IOSUtils

// iOS does not permit programmatically terminating the application.
export const exitApp = () => {}
export const getSupportedAbis = async() => ['arm64']
export const installApk = async(_filePath: string, _authority: string) => {
  throw new Error('iOS 版本请通过电脑重新签名安装 IPA')
}
export const screenkeepAwake = () => {
  global.lx.isScreenKeepAwake = true
  utils.setIdleTimerDisabled(true)
}
export const screenUnkeepAwake = () => {
  global.lx.isScreenKeepAwake = false
  utils.setIdleTimerDisabled(false)
}
export const getWIFIIPV4Address = async() => utils.getWIFIIPV4Address()
export const getDeviceName = async() => utils.getDeviceName()
export const getSystemLocales = async() => {
  const locale = (await utils.getSystemLocales()).toLowerCase()
  if (locale.startsWith('zh')) return /hant|tw|hk|mo/.test(locale) ? 'zh_tw' : 'zh_cn'
  return 'en_us'
}
// Now Playing controls use the audio session and need no notification permission.
export const isNotificationsEnabled = async() => true
export const requestNotificationPermission = async() => true
export const isIgnoringBatteryOptimization = async() => true
export const requestIgnoreBatteryOptimization = async() => true
export const shareText = async(_shareTitle: string, title: string, text: string): Promise<void> => {
  await Share.share({ title, message: text })
}
export const onScreenStateChange = (handler: (state: 'ON' | 'OFF') => void) => {
  const listener = AppState.addEventListener('change', state => { handler(state === 'active' ? 'ON' : 'OFF') })
  return () => { listener.remove() }
}
// Existing callers divide these dimensions by the display scale.
export const getWindowSize = async() => {
  const { width, height } = Dimensions.get('window')
  return { width: width * PixelRatio.get(), height: height * PixelRatio.get() }
}
export const onWindowSizeChange = (handler: (size: { width: number, height: number }) => void) => {
  const listener = Dimensions.addEventListener('change', ({ window: { width, height } }) => {
    handler({ width: width * PixelRatio.get(), height: height * PixelRatio.get() })
  })
  return () => { listener.remove() }
}
