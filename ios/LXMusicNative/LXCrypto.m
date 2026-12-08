#import "LXCrypto.h"
#import <CommonCrypto/CommonCrypto.h>
#import <Security/Security.h>

static void LXFail(NSString *message) {
  @throw [NSException exceptionWithName:@"LXCryptoError" reason:message userInfo:nil];
}
static NSData *LXBase64(NSString *text) {
  NSData *data = [[NSData alloc] initWithBase64EncodedString:text options:NSDataBase64DecodingIgnoreUnknownCharacters];
  if (!data) LXFail(@"Invalid base64 input");
  return data;
}
NSString *LXDigest(NSString *text, BOOL sha1) {
  NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
  unsigned char digest[CC_SHA1_DIGEST_LENGTH];
  if (sha1) CC_SHA1(data.bytes, (CC_LONG)data.length, digest);
  else CC_MD5(data.bytes, (CC_LONG)data.length, digest);
  NSMutableString *result = [NSMutableString string];
  for (NSUInteger i = 0; i < (sha1 ? CC_SHA1_DIGEST_LENGTH : CC_MD5_DIGEST_LENGTH); i++) [result appendFormat:@"%02x", digest[i]];
  return result;
}
NSString *LXAES(NSString *text, NSString *key, NSString *iv, NSString *mode, BOOL decrypt) {
  NSData *input = LXBase64(text), *keyData = LXBase64(key), *ivData = LXBase64(iv);
  if (keyData.length != 16 && keyData.length != 24 && keyData.length != 32) LXFail(@"Invalid AES key length");
  BOOL ecb = [mode isEqualToString:@"AES"] || [mode hasPrefix:@"AES/ECB/"];
  if (!ecb && ![mode isEqualToString:@"AES/CBC/PKCS7Padding"]) LXFail(@"Unsupported AES mode");
  // Java Cipher.getInstance("AES") uses ECB with PKCS5/7 padding.
  CCOptions options = [mode hasSuffix:@"NoPadding"] ? 0 : kCCOptionPKCS7Padding;
  if (ecb) options |= kCCOptionECBMode;
  uint8_t ivBytes[kCCBlockSizeAES128] = {0};
  memcpy(ivBytes, ivData.bytes, MIN(ivData.length, sizeof(ivBytes)));
  NSMutableData *output = [NSMutableData dataWithLength:input.length + kCCBlockSizeAES128];
  size_t length = 0;
  CCCryptorStatus status = CCCrypt(decrypt ? kCCDecrypt : kCCEncrypt, kCCAlgorithmAES, options,
    keyData.bytes, keyData.length, ecb ? NULL : ivBytes, input.bytes, input.length, output.mutableBytes, output.length, &length);
  if (status != kCCSuccess) LXFail([NSString stringWithFormat:@"AES failed (%d)", status]);
  output.length = length;
  return decrypt ? ([[NSString alloc] initWithData:output encoding:NSUTF8StringEncoding] ?: @"") : [output base64EncodedStringWithOptions:0];
}

// Security accepts PKCS#1; Android exchanges SPKI public keys and PKCS#8 private keys.
static NSData *LXDER(uint8_t tag, NSData *body) {
  NSMutableData *data = [NSMutableData dataWithBytes:&tag length:1];
  NSUInteger length = body.length;
  if (length < 128) { uint8_t byte = (uint8_t)length; [data appendBytes:&byte length:1]; }
  else {
    uint8_t bytes[sizeof(NSUInteger)], count = 0;
    for (NSUInteger n = length; n; n >>= 8) bytes[sizeof(bytes) - ++count] = n & 0xff;
    uint8_t marker = 0x80 | count;
    [data appendBytes:&marker length:1]; [data appendBytes:bytes + sizeof(bytes) - count length:count];
  }
  [data appendData:body]; return data;
}
static NSData *LXReadDER(NSData *data, NSUInteger *offset, uint8_t *tag) {
  const uint8_t *bytes = data.bytes;
  if (*offset + 2 > data.length) LXFail(@"Invalid RSA DER");
  *tag = bytes[(*offset)++]; NSUInteger length = bytes[(*offset)++];
  if (length & 0x80) {
    NSUInteger count = length & 0x7f; length = 0;
    if (!count || count > sizeof(NSUInteger) || *offset + count > data.length) LXFail(@"Invalid DER length");
    while (count--) length = (length << 8) | bytes[(*offset)++];
  }
  if (length > data.length - *offset) LXFail(@"Truncated RSA key");
  NSData *body = [data subdataWithRange:NSMakeRange(*offset, length)]; *offset += length; return body;
}
static NSData *LXUnwrapRSA(NSData *data, BOOL privateKey) {
  NSUInteger offset = 0; uint8_t tag = 0;
  NSData *sequence = LXReadDER(data, &offset, &tag);
  if (tag != 0x30) LXFail(@"Invalid RSA key sequence");
  offset = 0; LXReadDER(sequence, &offset, &tag);
  if (!privateKey && tag == 0x30) {
    NSData *bits = LXReadDER(sequence, &offset, &tag);
    if (tag != 0x03 || bits.length < 1 || ((const uint8_t *)bits.bytes)[0] != 0) LXFail(@"Invalid SPKI key");
    return [bits subdataWithRange:NSMakeRange(1, bits.length - 1)];
  }
  if (privateKey) {
    LXReadDER(sequence, &offset, &tag);
    if (tag == 0x30) {
      NSData *key = LXReadDER(sequence, &offset, &tag);
      if (tag != 0x04) LXFail(@"Invalid PKCS8 key");
      return key;
    }
  }
  return data;
}
static NSData *LXAlgorithm(void) {
  const uint8_t bytes[] = {0x30,0x0d,0x06,0x09,0x2a,0x86,0x48,0x86,0xf7,0x0d,0x01,0x01,0x01,0x05,0x00};
  return [NSData dataWithBytes:bytes length:sizeof(bytes)];
}
NSDictionary *LXGenerateRSA(void) {
  CFErrorRef error = NULL;
  SecKeyRef privateKey = SecKeyCreateRandomKey((__bridge CFDictionaryRef)@{(__bridge id)kSecAttrKeyType:(__bridge id)kSecAttrKeyTypeRSA, (__bridge id)kSecAttrKeySizeInBits:@2048}, &error);
  if (!privateKey) { NSString *message = [CFBridgingRelease(error) description]; LXFail(message); return nil; }
  SecKeyRef publicKey = SecKeyCopyPublicKey(privateKey);
  NSData *privateData = CFBridgingRelease(SecKeyCopyExternalRepresentation(privateKey, NULL));
  NSData *publicData = CFBridgingRelease(SecKeyCopyExternalRepresentation(publicKey, NULL));
  CFRelease(publicKey); CFRelease(privateKey);
  if (!privateData || !publicData) LXFail(@"Cannot export RSA key");
  uint8_t zero = 0;
  NSMutableData *bits = [NSMutableData dataWithBytes:&zero length:1]; [bits appendData:publicData];
  NSMutableData *spki = [LXAlgorithm() mutableCopy]; [spki appendData:LXDER(0x03, bits)];
  const uint8_t version[] = {0x02,0x01,0x00};
  NSMutableData *pkcs8 = [NSMutableData dataWithBytes:version length:sizeof(version)];
  [pkcs8 appendData:LXAlgorithm()]; [pkcs8 appendData:LXDER(0x04, privateData)];
  return @{@"publicKey":[[LXDER(0x30, spki) base64EncodedStringWithOptions:0] stringByAppendingString:@"\n"], @"privateKey":[[LXDER(0x30, pkcs8) base64EncodedStringWithOptions:0] stringByAppendingString:@"\n"]};
}
NSString *LXRSA(NSString *text, NSString *key, NSString *padding, BOOL decrypt) {
  BOOL raw = [padding isEqualToString:@"RSA/ECB/NoPadding"];
  if (!raw && ![padding isEqualToString:@"RSA/ECB/OAEPWithSHA1AndMGF1Padding"]) LXFail(@"Unsupported RSA padding");
  CFErrorRef error = NULL;
  NSData *keyData = LXUnwrapRSA(LXBase64(key), decrypt);
  SecKeyRef rsa = SecKeyCreateWithData((__bridge CFDataRef)keyData, (__bridge CFDictionaryRef)@{
    (__bridge id)kSecAttrKeyType:(__bridge id)kSecAttrKeyTypeRSA,
    (__bridge id)kSecAttrKeyClass:decrypt ? (__bridge id)kSecAttrKeyClassPrivate : (__bridge id)kSecAttrKeyClassPublic}, &error);
  if (!rsa) { NSString *message = [CFBridgingRelease(error) description]; LXFail(message); return nil; }
  NSData *input = LXBase64(text);
  if (raw && input.length < SecKeyGetBlockSize(rsa)) {
    NSMutableData *padded = [NSMutableData dataWithLength:SecKeyGetBlockSize(rsa) - input.length]; [padded appendData:input]; input = padded;
  }
  SecKeyAlgorithm algorithm = raw ? kSecKeyAlgorithmRSAEncryptionRaw : kSecKeyAlgorithmRSAEncryptionOAEPSHA1;
  CFDataRef output = decrypt ? SecKeyCreateDecryptedData(rsa, algorithm, (__bridge CFDataRef)input, &error)
                            : SecKeyCreateEncryptedData(rsa, algorithm, (__bridge CFDataRef)input, &error);
  CFRelease(rsa);
  if (!output) { NSString *message = [CFBridgingRelease(error) description]; LXFail(message); return nil; }
  NSData *result = CFBridgingRelease(output);
  return decrypt ? ([[NSString alloc] initWithData:result encoding:NSUTF8StringEncoding] ?: @"") : [result base64EncodedStringWithOptions:0];
}
