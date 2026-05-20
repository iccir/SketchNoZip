#import "NoZipWriter.h"


@implementation NoZipWriter {
    NSMutableDictionary *_subpathToDataMap;
}

- (instancetype) init
{
    if ((self = [super init])) {
        _subpathToDataMap = [NSMutableDictionary dictionary];
    }
    
    return self;
}

- (BOOL) open:(NSURL *)open error:(NSError **)error
{
    _fileURL = open;

    return YES;
}


- (void) addData:(NSData *)data forSubpath:(NSString *)subpath compressing:(BOOL)compressing
{
    [_subpathToDataMap setObject:data forKey:subpath];
}


- (BOOL) close:(NSError **)outError
{
    NSURL *baseURL = _fileURL;

    // Remove existing file or directory. Do not check error as this fails
    // if the file/directory doesn't exist
    [[NSFileManager defaultManager] removeItemAtURL:baseURL error:nil];

    NSError *error = nil;

    for (NSString *subpath in _subpathToDataMap) {
        NSURL *fullURL      = [baseURL URLByAppendingPathComponent:subpath];
        NSURL *directoryURL = [fullURL URLByDeletingLastPathComponent];

        [[NSFileManager defaultManager] createDirectoryAtURL: directoryURL
                                 withIntermediateDirectories: YES
                                                  attributes: nil
                                                       error: &error];

        if (error) break;

        NSData *data = [_subpathToDataMap objectForKey:subpath];
        [data writeToURL:fullURL options:NSDataWritingAtomic error:&error];

        if (error) break;
    }

    if (outError && error) *outError = error;
    
    return (error == nil);
}

@end
