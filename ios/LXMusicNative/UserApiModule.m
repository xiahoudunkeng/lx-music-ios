#import <math.h>
#import <React/RCTEventEmitter.h>
#import <JavaScriptCore/JavaScriptCore.h>
#import "LXCrypto.h"

@interface UserApiModule : RCTEventEmitter
@property(nonatomic, strong) JSContext *context;
@property(nonatomic, strong) dispatch_queue_t scriptQueue;
@property(nonatomic, copy) NSString *token;
@property(nonatomic) BOOL initialized;
@end

@implementation UserApiModule
RCT_EXPORT_MODULE()
+ (BOOL)requiresMainQueueSetup { return NO; }
- (instancetype)init {
  if ((self = [super init])) _scriptQueue = dispatch_queue_create("cn.toside.music.user-api", DISPATCH_QUEUE_SERIAL);
  return self;
}
- (dispatch_queue_t)methodQueue { return self.scriptQueue; }
- (NSArray<NSString *> *)supportedEvents { return @[@"api-action"]; }
- (void)emit:(NSString *)action data:(NSString *)data {
  if ([action isEqualToString:@"init"]) {
    if (self.initialized) return;
    self.initialized = YES;
  }
  [self sendEventWithName:@"api-action" body:@{@"action":action, @"data":data ?: @"null"}];
}
- (void)fail:(NSString *)message {
  NSData *json = [NSJSONSerialization dataWithJSONObject:@{@"status":@NO, @"info":[NSNull null], @"errorMessage":message ?: @"Script error"} options:0 error:nil];
  [self emit:@"init" data:[[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding]];
}
- (void)call:(NSString *)action data:(id)data {
  if (!self.context) return;
  [self.context[@"__lx_native__"] callWithArguments:@[self.token, action, data ?: [NSNull null]]];
}
RCT_EXPORT_METHOD(loadScript:(NSDictionary *)info) {
  self.context = nil;
  self.initialized = NO;
  self.token = NSUUID.UUID.UUIDString;
  NSString *token = self.token;
  self.context = [[JSContext alloc] init];
  __weak UserApiModule *weakSelf = self;
  self.context.exceptionHandler = ^(JSContext *context, JSValue *exception) {
    context.exception = exception;
    [weakSelf sendEventWithName:@"api-action" body:@{@"action":@"log", @"type":@"error", @"log":[exception toString] ?: @"Script error"}];
    [weakSelf fail:[exception toString]];
  };
  self.context[@"__lx_native_call__"] = ^(NSString *key, NSString *action, NSString *data) {
    if ([weakSelf.token isEqualToString:key]) [weakSelf emit:action data:data];
  };
  self.context[@"__lx_native_call__set_timeout"] = ^(NSNumber *identifier, double delay) {
    UserApiModule *owner = weakSelf;
    if (!owner || !isfinite(delay)) return;
    delay = MAX(0, MIN(delay, 2147483647));
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_MSEC)), owner.scriptQueue, ^{
      if ([weakSelf.token isEqualToString:token]) [weakSelf call:@"__set_timeout__" data:identifier.stringValue];
    });
  };
  self.context[@"__lx_native_call__utils_str2b64"] = ^NSString *(NSString *text) {
    return [[text dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0];
  };
  self.context[@"__lx_native_call__utils_b642buf"] = ^NSString *(NSString *text) {
    NSData *data = [[NSData alloc] initWithBase64EncodedString:text options:NSDataBase64DecodingIgnoreUnknownCharacters];
    NSMutableArray *bytes = [NSMutableArray arrayWithCapacity:data.length];
    const uint8_t *buffer = data.bytes;
    for (NSUInteger i = 0; i < data.length; i++) [bytes addObject:@(buffer[i])];
    NSData *json = [NSJSONSerialization dataWithJSONObject:bytes options:0 error:nil];
    return [[NSString alloc] initWithData:json encoding:NSUTF8StringEncoding];
  };
  self.context[@"__lx_native_call__utils_str2md5"] = ^NSString *(NSString *text) {
    return LXDigest(text.stringByRemovingPercentEncoding ?: text, NO);
  };
  self.context[@"__lx_native_call__utils_aes_encrypt"] = ^NSString *(NSString *text, NSString *key, NSString *iv, NSString *mode) {
    @try { return LXAES(text, key, iv, mode, NO); }
    @catch (NSException *e) { [JSContext currentContext].exception = [JSValue valueWithNewErrorFromMessage:e.reason inContext:[JSContext currentContext]]; return @""; }
  };
  self.context[@"__lx_native_call__utils_rsa_encrypt"] = ^NSString *(NSString *text, NSString *key, NSString *padding) {
    @try { return LXRSA(text, key, padding, NO); }
    @catch (NSException *e) { [JSContext currentContext].exception = [JSValue valueWithNewErrorFromMessage:e.reason inContext:[JSContext currentContext]]; return @""; }
  };
  for (NSString *level in @[@"log", @"info", @"warn", @"error", @"debug"]) {
    // Convert in JS so multiple arguments and objects are preserved in the log.
    self.context[[NSString stringWithFormat:@"__lx_log_%@", level]] = ^(NSString *text) {
      [weakSelf sendEventWithName:@"api-action" body:@{@"action":@"log", @"type":level, @"log":text ?: @""}];
    };
  }
  [self.context evaluateScript:@"globalThis.console = {}; ['log','info','warn','error','debug'].forEach(level => { console[level] = (...args) => globalThis['__lx_log_' + level](args.map(v => typeof v === 'string' ? v : JSON.stringify(v)).join(' ')); });"];
  NSBundle *bundle = [NSBundle bundleWithURL:[[NSBundle bundleForClass:self.class] URLForResource:@"LXMusicNative" withExtension:@"bundle"]];
  NSString *preloadPath = [bundle pathForResource:@"user-api-preload" ofType:@"js"];
  NSError *error = nil;
  NSString *preload = preloadPath ? [NSString stringWithContentsOfFile:preloadPath encoding:NSUTF8StringEncoding error:&error] : nil;
  if (!preload) { [self fail:@"Missing user-api-preload.js resource"]; return; }
  [self.context evaluateScript:preload withSourceURL:[NSURL URLWithString:@"lx-preload.js"]];
  if (self.context.exception) return;
  [self.context[@"lx_setup"] callWithArguments:@[token, info[@"id"] ?: @"", info[@"name"] ?: @"", info[@"description"] ?: @"", info[@"version"] ?: @"", info[@"author"] ?: @"", info[@"homepage"] ?: @"", info[@"script"] ?: @""]];
  if (self.context.exception) return;
  [self.context evaluateScript:info[@"script"] ?: @"" withSourceURL:[NSURL URLWithString:@"lx-user-source.js"]];
}
RCT_EXPORT_METHOD(sendAction:(NSString *)action data:(NSString *)data) { [self call:action data:data]; }
RCT_EXPORT_METHOD(destroy) { self.token = nil; self.context = nil; }
- (void)invalidate { dispatch_async(self.scriptQueue, ^{ self.token = nil; self.context = nil; }); [super invalidate]; }
@end
