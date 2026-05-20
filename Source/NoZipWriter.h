#import <Foundation/Foundation.h>

@interface NoZipWriter : NSObject

- (BOOL) open:(NSURL *)open error:(NSError **)error;
- (void) addData:(NSData *)data forSubpath:(NSString *)subpath compressing:(BOOL)compressing;
- (BOOL) close:(NSError **)outError;

@property (nonatomic, copy) NSURL *fileURL;

@end
