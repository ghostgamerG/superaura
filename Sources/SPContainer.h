#import <Foundation/Foundation.h>
@interface SPContainer : NSObject
+ (NSString *)dataPathForBundle:(NSString *)bundle rel:(NSString *)rel error:(NSString **)error;
+ (BOOL)isRunning:(NSString *)bundle;
@end

