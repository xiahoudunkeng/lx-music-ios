#import <Foundation/Foundation.h>

NSString *LXDigest(NSString *text, BOOL sha1);
NSString *LXAES(NSString *text, NSString *key, NSString *iv, NSString *mode, BOOL decrypt);
NSString *LXRSA(NSString *text, NSString *key, NSString *padding, BOOL decrypt);
NSDictionary *LXGenerateRSA(void);
