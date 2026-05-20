#import <Foundation/Foundation.h>


#pragma mark - Reading

@interface BCZipReader : NSObject
@end

@interface BCJSONDecoder : NSObject
+ (id) convertDataToJSONObject:(NSData *)data error:(NSError **)error;
@property (copy, nonatomic) NSError *error;
@end

@interface BCJSONZippedDecoder : BCJSONDecoder
@property (nonatomic) BCZipReader *reader;
@property (nonatomic) NSURL *url;
@end

@interface MSJSONZippedUnarchiver : NSObject
@property (nonatomic) BCJSONZippedDecoder *zipDecoder;
@end

@interface MSDocumentZippedJSONReader : NSObject
- (instancetype) initWithFileURL:(NSURL *)URL;
@property (nonatomic) MSJSONZippedUnarchiver *unarchiver;
@end


#pragma mark - Writing

@interface BCZipWriter : NSObject
- (void) closeZip;
@end

@interface BCJSONEncoder : NSObject
- (BOOL) encodeRootObject:(id)object error:(NSError **)error;
@end

@interface BCJSONZippedEncoder : BCJSONEncoder
@property (nonatomic) BCZipWriter *zipWriter;
@end

@interface MSJSONZippedArchiver : BCJSONZippedEncoder
@end

@interface MSDocumentWriter : NSObject
@property (nonatomic) MSJSONZippedArchiver *archiver;
@end
