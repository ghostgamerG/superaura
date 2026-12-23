#import <Foundation/Foundation.h>
@interface Container : NSObject
+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error;
@end
