#import <React/RCTBridgeModule.h>
#import <React/RCTUtils.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <UIKit/UIKit.h>

@interface IOSFilePicker : NSObject <RCTBridgeModule, UIDocumentPickerDelegate>
@property(nonatomic, copy) RCTPromiseResolveBlock resolve;
@property(nonatomic, copy) RCTPromiseRejectBlock reject;
@property(nonatomic, copy) NSDictionary *options;
@end
@implementation IOSFilePicker
RCT_EXPORT_MODULE()
+ (BOOL)requiresMainQueueSetup { return YES; }
- (dispatch_queue_t)methodQueue { return dispatch_get_main_queue(); }
RCT_EXPORT_METHOD(openDocument:(NSDictionary *)options resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  if (self.resolve) { reject(@"PICKER_BUSY", @"A file picker is already open", nil); return; }
  UIViewController *presenter = RCTPresentedViewController();
  if (!presenter) { reject(@"PICKER_UNAVAILABLE", @"No active window", nil); return; }
  // Source scripts can have nonstandard type declarations; validate the extension after selection.
  UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:@[UTTypeItem] asCopy:YES];
  picker.allowsMultipleSelection = NO; picker.delegate = self;
  self.resolve = resolve; self.reject = reject; self.options = options;
  [presenter presentViewController:picker animated:YES completion:nil];
}
- (void)clear { self.resolve = nil; self.reject = nil; self.options = nil; }
- (void)documentPickerWasCancelled:(UIDocumentPickerViewController *)controller {
  if (self.resolve) self.resolve([NSNull null]);
  [self clear];
}
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
  NSURL *url = urls.firstObject;
  if (!url || !self.resolve) { [self documentPickerWasCancelled:controller]; return; }
  BOOL scoped = [url startAccessingSecurityScopedResource];
  NSError *error = nil;
  NSString *targetBase = self.options[@"toPath"];
  NSString *extension = url.pathExtension;
  NSString *target = targetBase.length ? (extension.length ? [targetBase stringByAppendingPathExtension:extension] : targetBase)
    : [[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString] stringByAppendingPathComponent:url.lastPathComponent];
  NSFileManager *manager = NSFileManager.defaultManager;
  NSString *home = [NSHomeDirectory() stringByAppendingString:@"/"];
  target = target.stringByStandardizingPath;
  if (![target hasPrefix:home]) error = [NSError errorWithDomain:@"LXFilePicker" code:1 userInfo:@{NSLocalizedDescriptionKey:@"Import destination must be inside the app sandbox"}];
  if (!error) [manager createDirectoryAtPath:target.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:&error];
  if (!error && [manager fileExistsAtPath:target]) [manager removeItemAtPath:target error:&error];
  if (!error) [manager copyItemAtURL:url toURL:[NSURL fileURLWithPath:target] error:&error];
  if (scoped) [url stopAccessingSecurityScopedResource];
  if (error) self.reject(@"IMPORT_FAILED", error.localizedDescription, error);
  else {
    NSDictionary *attributes = [manager attributesOfItemAtPath:target error:&error];
    NSString *data = target;
    NSString *encoding = self.options[@"encoding"];
    if (encoding) {
      NSData *bytes = [NSData dataWithContentsOfFile:target options:0 error:&error];
      data = [encoding isEqualToString:@"base64"] ? [bytes base64EncodedStringWithOptions:0] : [[NSString alloc] initWithData:bytes encoding:NSUTF8StringEncoding];
      if (!data && !error) error = [NSError errorWithDomain:@"LXFilePicker" code:2 userInfo:@{NSLocalizedDescriptionKey:@"File is not valid UTF-8"}];
    }
    if (error) self.reject(@"READ_FAILED", error.localizedDescription, error);
    else self.resolve(@{@"name":url.lastPathComponent, @"path":target, @"data":data ?: @"", @"isDirectory":@NO, @"isFile":@YES, @"canRead":@YES,
      @"size":attributes[NSFileSize] ?: @0, @"lastModified":@([attributes[NSFileModificationDate] timeIntervalSince1970] * 1000), @"mimeType":@"application/octet-stream"});
  }
  [self clear];
}
@end
