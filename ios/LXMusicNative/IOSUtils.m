#import <React/RCTBridgeModule.h>
#import <React/RCTUtils.h>
#import <UIKit/UIKit.h>
#import <CoreText/CoreText.h>
#import <ifaddrs.h>
#import <arpa/inet.h>

@interface IOSUtils : NSObject <RCTBridgeModule>
@end
@implementation IOSUtils
RCT_EXPORT_MODULE()
+ (BOOL)requiresMainQueueSetup { return YES; }
- (dispatch_queue_t)methodQueue { return dispatch_get_main_queue(); }
- (instancetype)init {
  if ((self = [super init])) {
    NSURL *bundleURL = [[NSBundle bundleForClass:self.class] URLForResource:@"LXMusicNative" withExtension:@"bundle"];
    NSURL *font = [[NSBundle bundleWithURL:bundleURL] URLForResource:@"icomoon" withExtension:@"ttf"];
    if (font) CTFontManagerRegisterFontsForURL((__bridge CFURLRef)font, kCTFontManagerScopeProcess, NULL);
  }
  return self;
}
RCT_EXPORT_METHOD(setIdleTimerDisabled:(BOOL)disabled) { UIApplication.sharedApplication.idleTimerDisabled = disabled; }
RCT_EXPORT_METHOD(getDeviceName:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) { resolve(UIDevice.currentDevice.name); }
RCT_EXPORT_METHOD(getSystemLocales:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  resolve([(NSLocale.preferredLanguages.firstObject ?: @"en") stringByReplacingOccurrencesOfString:@"_" withString:@"-"]);
}
RCT_EXPORT_METHOD(getWIFIIPV4Address:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  struct ifaddrs *interfaces = NULL; NSString *address = @"";
  if (getifaddrs(&interfaces) == 0) {
    for (struct ifaddrs *item = interfaces; item; item = item->ifa_next) {
      if (item->ifa_addr && item->ifa_addr->sa_family == AF_INET && strcmp(item->ifa_name, "en0") == 0) {
        char buffer[INET_ADDRSTRLEN];
        if (inet_ntop(AF_INET, &((struct sockaddr_in *)item->ifa_addr)->sin_addr, buffer, sizeof(buffer))) address = [NSString stringWithUTF8String:buffer];
        break;
      }
    }
    freeifaddrs(interfaces);
  }
  resolve(address);
}
RCT_EXPORT_METHOD(toast:(NSString *)message duration:(double)duration) {
  UIView *host = RCTPresentedViewController().view;
  if (!host) return;
  UILabel *label = [[UILabel alloc] init];
  label.text = message; label.numberOfLines = 0; label.textAlignment = NSTextAlignmentCenter;
  label.textColor = UIColor.whiteColor; label.backgroundColor = [UIColor.blackColor colorWithAlphaComponent:0.82];
  label.font = [UIFont systemFontOfSize:14]; label.layer.cornerRadius = 10; label.clipsToBounds = YES;
  CGFloat width = MIN(host.bounds.size.width - 48, 360);
  CGSize size = [label sizeThatFits:CGSizeMake(width - 24, CGFLOAT_MAX)];
  label.frame = CGRectMake((host.bounds.size.width - width) / 2, host.bounds.size.height - host.safeAreaInsets.bottom - size.height - 80, width, size.height + 24);
  [host addSubview:label];
  [UIView animateWithDuration:0.25 delay:duration options:0 animations:^{ label.alpha = 0; } completion:^(BOOL finished) { [label removeFromSuperview]; }];
}
@end
