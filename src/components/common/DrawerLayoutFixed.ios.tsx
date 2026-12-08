import { forwardRef, useCallback, useEffect, useImperativeHandle, useMemo, useRef, useState } from 'react'
import { Animated, Keyboard, PanResponder, Pressable, StyleSheet, View, type DrawerLayoutAndroidProps, type LayoutChangeEvent } from 'react-native'
import { usePageVisible } from '@/store/common/hook'
import type { COMPONENT_IDS } from '@/config/constant'

interface Props extends DrawerLayoutAndroidProps {
  visibleNavNames: COMPONENT_IDS[]
  widthPercentage: number
  widthPercentageMax?: number
}
export interface DrawerLayoutFixedType {
  openDrawer: () => void
  closeDrawer: () => void
  fixWidth: () => void
}

// The shared UI uses Android's drawer. Keep its public interface on iOS.
export default forwardRef<DrawerLayoutFixedType, Props>(({ children, renderNavigationView, visibleNavNames, widthPercentage, widthPercentageMax, drawerPosition = 'left', drawerBackgroundColor = 'white', style, onDrawerOpen, onDrawerClose }, ref) => {
  const progress = useRef(new Animated.Value(0)).current
  const open = useRef(false)
  const [mounted, setMounted] = useState(false)
  const [width, setWidth] = useState(0)
  const drawerWidth = Math.min(width * widthPercentage, widthPercentageMax ?? width)
  const right = drawerPosition === 'right'

  const setOpen = useCallback((next: boolean) => {
    Keyboard.dismiss()
    progress.stopAnimation()
    if (next) setMounted(true)
    const changed = open.current !== next
    open.current = next
    Animated.timing(progress, { toValue: next ? 1 : 0, duration: 200, useNativeDriver: true }).start(({ finished }) => {
      if (!finished) return
      if (!next) setMounted(false)
      if (changed) {
        if (next) onDrawerOpen?.()
        else onDrawerClose?.()
      }
    })
  }, [onDrawerClose, onDrawerOpen, progress])
  useImperativeHandle(ref, () => ({
    openDrawer: () => { setOpen(true) },
    closeDrawer: () => { setOpen(false) },
    fixWidth: () => {},
  }), [setOpen])
  usePageVisible(visibleNavNames, useCallback(visible => { if (!visible) setOpen(false) }, [setOpen]))
  useEffect(() => () => { progress.stopAnimation() }, [progress])

  const gestures = useMemo(() => PanResponder.create({
    onMoveShouldSetPanResponder: (_, gesture) => {
      const edge = right ? gesture.x0 >= width - 24 : gesture.x0 <= 24
      return (open.current || edge) && Math.abs(gesture.dx) > 12 && Math.abs(gesture.dx) > Math.abs(gesture.dy) * 1.5
    },
    onPanResponderGrant: () => { progress.stopAnimation(); setMounted(true); Keyboard.dismiss() },
    onPanResponderMove: (_, gesture) => {
      if (!drawerWidth) return
      const movement = (right ? -gesture.dx : gesture.dx) / drawerWidth
      progress.setValue(Math.max(0, Math.min(1, (open.current ? 1 : 0) + movement)))
    },
    onPanResponderRelease: (_, gesture) => {
      const movement = right ? -gesture.dx : gesture.dx
      setOpen(open.current ? movement > -drawerWidth * 0.25 : movement > drawerWidth * 0.25)
    },
    onPanResponderTerminate: () => { setOpen(open.current) },
  }), [drawerWidth, progress, right, setOpen, width])
  const onLayout = ({ nativeEvent: { layout } }: LayoutChangeEvent) => { setWidth(layout.width) }
  return (
    <View style={[{ flex: 1 }, style]} onLayout={onLayout} {...gestures.panHandlers}>
      {children}
      {mounted ? (
        <View style={StyleSheet.absoluteFill} accessibilityViewIsModal>
          <Animated.View style={[StyleSheet.absoluteFill, { backgroundColor: 'black', opacity: progress.interpolate({ inputRange: [0, 1], outputRange: [0, 0.4] }) }]}>
            <Pressable style={StyleSheet.absoluteFill} accessibilityRole="button" accessibilityLabel="关闭侧栏" onPress={() => { setOpen(false) }} />
          </Animated.View>
          <Animated.View style={{ position: 'absolute', top: 0, bottom: 0, left: right ? undefined : 0, right: right ? 0 : undefined, width: drawerWidth, backgroundColor: drawerBackgroundColor, transform: [{ translateX: progress.interpolate({ inputRange: [0, 1], outputRange: [right ? drawerWidth : -drawerWidth, 0] }) }] }}>
            {renderNavigationView()}
          </Animated.View>
        </View>
      ) : null}
    </View>
  )
})
