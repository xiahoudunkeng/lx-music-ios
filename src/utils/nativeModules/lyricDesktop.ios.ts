// iOS has no cross-application floating lyric window. In-app lyrics remain available.
const noop = async(..._args: unknown[]): Promise<void> => {}
export const themes = noop
export const textPositionX = noop
export const textPositionY = noop
export const setSendLyricTextEvent = noop
export const showDesktopLyricView = noop
export const hideDesktopLyricView = noop
export const play = noop
export const pause = noop
export const setLyric = noop
export const setPlaybackRate = noop
export const toggleTranslation = noop
export const toggleRoma = noop
export const toggleLock = noop
export const setColor = noop
export const setAlpha = noop
export const setTextSize = noop
export const setShowToggleAnima = noop
export const setSingleLine = noop
export const setPosition = noop
export const setMaxLineNum = noop
export const setWidth = noop
export const fixViewPosition = noop
export const setLyricTextPosition = noop
export const checkOverlayPermission = noop
export const openOverlayPermissionActivity = noop
export const onPositionChange = (_handler: (position: { x: number, y: number }) => void) => () => {}
export const onLyricLinePlay = (_handler: (lineInfo: { text: string, extendedLyrics: string[] }) => void) => () => {}
