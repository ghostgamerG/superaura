#import <Foundation/Foundation.h>
@interface SPContainer : NSObject
+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error;
+ (BOOL)isRunning:(NSString *)bundle;
@end

