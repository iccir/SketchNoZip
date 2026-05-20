#import <Foundation/Foundation.h>

@interface NoZipReader : NSObject

- (instancetype) initWithFileURL:(NSURL *)fileURL;

- (BOOL) containsFileAtSubpath:(NSString *)subpath;
- (NSArray *) filePathsInSubpath:(NSString *)subpath error:(NSError **)error;
- (NSData *) rawDataAtSubpath:(NSString *)subpath error:(NSError **)error;

@property (nonatomic, copy) NSURL *fileURL;
@property (nonatomic) NSError *error;

@end
