#import <math.h>
#import <React/RCTBridgeModule.h>
#import <AVFoundation/AVFoundation.h>

@interface IOSMediaMetadata : NSObject <RCTBridgeModule>
@end
@implementation IOSMediaMetadata
RCT_EXPORT_MODULE()
+ (BOOL)requiresMainQueueSetup { return NO; }
RCT_EXPORT_METHOD(readMetadata:(NSString *)path resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  NSURL *url = [path hasPrefix:@"file://"] ? [NSURL URLWithString:path] : [NSURL fileURLWithPath:path];
  AVURLAsset *asset = [AVURLAsset URLAssetWithURL:url options:nil];
  [asset loadValuesAsynchronouslyForKeys:@[@"commonMetadata", @"duration"] completionHandler:^{
    NSError *error = nil;
    if ([asset statusOfValueForKey:@"duration" error:&error] == AVKeyValueStatusFailed) { reject(@"METADATA_ERROR", error.localizedDescription, error); return; }
    NSMutableDictionary *result = [@{@"name":url.lastPathComponent.stringByDeletingPathExtension, @"singer":@"", @"albumName":@"",
      @"type":url.pathExtension.lowercaseString, @"ext":url.pathExtension.lowercaseString, @"bitrate":@"", @"interval":@0, @"size":@0} mutableCopy];
    for (AVAssetTrack *track in [asset tracksWithMediaType:AVMediaTypeAudio]) {
      if (track.estimatedDataRate > 0) { result[@"bitrate"] = [NSString stringWithFormat:@"%.0f", track.estimatedDataRate / 1000]; break; }
    }
    double duration = CMTimeGetSeconds(asset.duration);
    if (isfinite(duration)) result[@"interval"] = @(duration);
    NSDictionary *attributes = [NSFileManager.defaultManager attributesOfItemAtPath:url.path error:nil];
    result[@"size"] = attributes[NSFileSize] ?: @0;
    for (AVMetadataItem *item in asset.commonMetadata) {
      if ([item.commonKey isEqualToString:AVMetadataCommonKeyTitle]) result[@"name"] = item.stringValue ?: result[@"name"];
      if ([item.commonKey isEqualToString:AVMetadataCommonKeyArtist]) result[@"singer"] = item.stringValue ?: @"";
      if ([item.commonKey isEqualToString:AVMetadataCommonKeyAlbumName]) result[@"albumName"] = item.stringValue ?: @"";
    }
    resolve(result);
  }];
}
@end
