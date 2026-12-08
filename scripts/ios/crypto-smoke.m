#import <Foundation/Foundation.h>
#import "LXCrypto.h"

static void Check(BOOL passed, NSString *label) {
  if (!passed) { fprintf(stderr, "FAIL: %s\n", label.UTF8String); exit(1); }
}
int main(void) {
  @autoreleasepool {
    @try {
      Check([LXDigest(@"abc", NO) isEqualToString:@"900150983cd24fb0d6963f7d28e17f72"], @"MD5");
      Check([LXDigest(@"abc", YES) isEqualToString:@"a9993e364706816aba3e25717850c26c9cd0d89d"], @"SHA1");
      NSString *key = @"MDEyMzQ1Njc4OWFiY2RlZg==", *iv = @"YWJjZGVmMDEyMzQ1Njc4OQ==";
      NSString *plain = [[@"hello 洛雪" dataUsingEncoding:NSUTF8StringEncoding] base64EncodedStringWithOptions:0];
      NSString *cbc = LXAES(plain, key, iv, @"AES/CBC/PKCS7Padding", NO);
      Check([cbc isEqualToString:@"3E9shnq8KqjLg6eDEkS9Og=="], @"AES-CBC matches Node crypto");
      Check([LXAES(cbc, key, iv, @"AES/CBC/PKCS7Padding", YES) isEqualToString:@"hello 洛雪"], @"AES-CBC UTF-8 round trip");
      Check([LXAES(@"aGVsbG8=", key, @"", @"AES", NO) isEqualToString:@"Z0x+8454yr2c7JwSWCOmOQ=="], @"AES default ECB padding matches Java");
      NSDictionary *pair = LXGenerateRSA();
      NSString *oaep = @"RSA/ECB/OAEPWithSHA1AndMGF1Padding";
      NSString *encrypted = LXRSA(plain, pair[@"publicKey"], oaep, NO);
      Check([LXRSA(encrypted, pair[@"privateKey"], oaep, YES) isEqualToString:@"hello 洛雪"], @"RSA SPKI/PKCS8 OAEP round trip");
      NSString *raw = LXRSA(@"cmF3IGZpeHR1cmU=", @"MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAnEFJDtApXIitFaIGcy125EXz2TdFruAvH2Kg+s7UMQNACa/hAFX5P5joEKoPCUt2oW9bB9tm4emBZkDvIrDHyuv9bMNGZXkm1uTOa67tdJ/n9bRqWz1rMxJZAesLrgcKBBLxyr01Um0U+C2d1NPKaqSJzSrVyYeJmZ45/aWARa0lTE6G4gydBq7uIOpWUbqBWxdBsnVM+Y20h21KAAK/HG1fG72Rr/jZJLvj8BNQGyBEuhWkCOBLg1rdCz+OEjFgs/yzwXSl0pbk1GDTYO/EhZyqhr74Zev0pkk4hb8J07zo797sBIJ/vE125RJ9U3c3TC2rhInjhQNG7RXO2BbwHwIDAQAB", @"RSA/ECB/NoPadding", NO);
      Check([raw isEqualToString:@"C4N0zRjj4XaCqLpUHvvnzNBn50DhMrf+luVy1cfnbaUqnij3YTh2mReBJ67rtTc6ZQLYxoQ7/KFZkxsuTbFclglZ6eF9lun0L5bOIGgbauod7a7iIlb+VsFf5Q/6QHuNAjEIqzaMPmoW6YpHSMEl9RX+IRigZKNj4rdDjH6RXv5AMwvxdh8H53Q/kFDtkZVpNg4UKAIR6Wvw0Q63iZtYfZLZm5/mtjCOJn81Q1mscTIoxDV+/1upHuD39+i2h1PjI1axJ/M0lr+pWVX10DOlnCu0i0VHtF30cG9m3pKiiTOj/ppL4RhzHtTtEzD06NYPlhm6/RM0xqTvX2NHS6SBrA=="], @"RSA raw short input matches Node crypto");
      BOOL rejected = NO;
      @try { LXAES(plain, @"YQ==", iv, @"AES/CBC/PKCS7Padding", NO); } @catch (NSException *e) { rejected = YES; }
      Check(rejected, @"Reject invalid AES keys");
      puts("Native crypto smoke checks passed");
    } @catch (NSException *exception) {
      fprintf(stderr, "Native crypto exception: %s\n", exception.reason.UTF8String); return 1;
    }
  }
  return 0;
}
