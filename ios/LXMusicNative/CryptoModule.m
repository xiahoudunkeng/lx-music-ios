#import <React/RCTBridgeModule.h>
#import "LXCrypto.h"

@interface CryptoModule : NSObject <RCTBridgeModule>
@end
@implementation CryptoModule
RCT_EXPORT_MODULE()
+ (BOOL)requiresMainQueueSetup { return NO; }
RCT_EXPORT_METHOD(generateRsaKey:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  @try { resolve(LXGenerateRSA()); } @catch (NSException *e) { reject(@"CRYPTO_ERROR", e.reason, nil); }
}
RCT_EXPORT_METHOD(sha1:(NSString *)text resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  resolve(LXDigest(text, YES));
}

RCT_EXPORT_BLOCKING_SYNCHRONOUS_METHOD(aesEncryptSync:(NSString *)text key:(NSString *)key iv:(NSString *)iv mode:(NSString *)mode) {
  @try { return LXAES(text, key, iv, mode, NO); } @catch (NSException *e) { return @""; }
}
RCT_EXPORT_METHOD(aesEncrypt:(NSString *)text key:(NSString *)key iv:(NSString *)iv mode:(NSString *)mode resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  @try { resolve(LXAES(text, key, iv, mode, NO)); } @catch (NSException *e) { reject(@"CRYPTO_ERROR", e.reason, nil); }
}

RCT_EXPORT_BLOCKING_SYNCHRONOUS_METHOD(aesDecryptSync:(NSString *)text key:(NSString *)key iv:(NSString *)iv mode:(NSString *)mode) {
  @try { return LXAES(text, key, iv, mode, YES); } @catch (NSException *e) { return @""; }
}
RCT_EXPORT_METHOD(aesDecrypt:(NSString *)text key:(NSString *)key iv:(NSString *)iv mode:(NSString *)mode resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  @try { resolve(LXAES(text, key, iv, mode, YES)); } @catch (NSException *e) { reject(@"CRYPTO_ERROR", e.reason, nil); }
}

RCT_EXPORT_BLOCKING_SYNCHRONOUS_METHOD(rsaEncryptSync:(NSString *)text key:(NSString *)key padding:(NSString *)padding) {
  @try { return LXRSA(text, key, padding, NO); } @catch (NSException *e) { return @""; }
}
RCT_EXPORT_METHOD(rsaEncrypt:(NSString *)text key:(NSString *)key padding:(NSString *)padding resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  @try { resolve(LXRSA(text, key, padding, NO)); } @catch (NSException *e) { reject(@"CRYPTO_ERROR", e.reason, nil); }
}

RCT_EXPORT_BLOCKING_SYNCHRONOUS_METHOD(rsaDecryptSync:(NSString *)text key:(NSString *)key padding:(NSString *)padding) {
  @try { return LXRSA(text, key, padding, YES); } @catch (NSException *e) { return @""; }
}
RCT_EXPORT_METHOD(rsaDecrypt:(NSString *)text key:(NSString *)key padding:(NSString *)padding resolver:(RCTPromiseResolveBlock)resolve rejecter:(RCTPromiseRejectBlock)reject) {
  @try { resolve(LXRSA(text, key, padding, YES)); } @catch (NSException *e) { reject(@"CRYPTO_ERROR", e.reason, nil); }
}
@end
