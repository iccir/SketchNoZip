#import "NoZipReader.h"


@implementation NoZipReader

- (instancetype) initWithFileURL:(NSURL *)fileURL
{
    if ((self = [super init])) {
        _fileURL = fileURL;
    }
    
    return self;
}


- (BOOL) containsFileAtSubpath:(NSString *)subpath
{
    NSString *fullPath = [[_fileURL path] stringByAppendingPathComponent:subpath];


    BOOL result = [[NSFileManager defaultManager] fileExistsAtPath:fullPath];
    NSLog(@"containsFileAtSubpath: %@ -> %ld", subpath, (long)result);
    return result;

}


- (NSArray *) filePathsInSubpath:(NSString *)subpath error:(NSError **)outError
{
    NSString *fullPath = [[_fileURL path] stringByAppendingPathComponent:subpath];

    BOOL isDirectory = NO;
    if (
        ![[NSFileManager defaultManager] fileExistsAtPath:fullPath isDirectory:&isDirectory] ||
        !isDirectory
    ) {
        return [NSArray array];
    }

    NSError *error = nil;
    NSArray *result = [[NSFileManager defaultManager] contentsOfDirectoryAtPath:fullPath error:&error];
    
    if (error) {
        if (![self error]) [self setError:error];
        if (outError) *outError = error;
    }

    return result;
}


- (id) rawDataAtSubpath:(NSString *)subpath error:(NSError **)outError
{
    NSString *fullPath = [[_fileURL path] stringByAppendingPathComponent:subpath];

    NSLog(@"Raw data at subpath: %@", subpath);
    NSError *error = nil;
    NSData  *data = [NSData dataWithContentsOfFile:fullPath options:0 error:&error];

    NSLog(@"fullPath = %@, error = %@", fullPath, error);

    if (error) {
        if (![self error]) [self setError:error];
        if (outError) *outError = error;
    }

    return data;
}

@end
