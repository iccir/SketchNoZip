@import Foundation;

#import <objc/runtime.h>

#import "SketchDefines.h"
#import "NoZipReader.h"
#import "NoZipWriter.h"


#pragma mark - Swizzle

static void sSwizzleClass(char plusOrMinus, Class from, Class into)
{
    if (!from || !into) {
        NSLog(@"SwizzleClass(): nil class. from=%@, to=%@", from, into);
        return;
    }

    unsigned int count;
    Method *methodList = class_copyMethodList(from, &count); 

    for (unsigned int i = 0; i < count; i++) {
        Method method = methodList[i];
        
        IMP fromIMP = method_getImplementation(method);
        SEL fromSEL = method_getName(method);
        const char *fromTypes = method_getTypeEncoding(method);

        const char *name = sel_getName(fromSEL);

        if (strncmp(name, "_swizzle_", strlen("_swizzle_")) == 0) {
            const char *nameWithoutPrefix = name + strlen("_swizzle_");
            
            SEL intoSEL = sel_registerName(nameWithoutPrefix);
            Method intoMethod = class_getInstanceMethod(into, intoSEL);

            if (!intoMethod) {
                NSLog(@"Method not found: %c[%@ %@]", plusOrMinus, NSStringFromClass(into), NSStringFromSelector(intoSEL));
                continue;
            }
            
            IMP intoIMP = method_getImplementation(intoMethod);
            const char *intoTypes = method_getTypeEncoding(intoMethod);

            if (strcmp(fromTypes, intoTypes) != 0) {
                NSLog(
                    @"Types not equal for %c[%@ %@]\n"
                    "    fromTypes: %s\n"
                    "    intoTypes: %s",
                    plusOrMinus, NSStringFromClass(into), NSStringFromSelector(intoSEL),
                    fromTypes,
                    intoTypes
                );
                    
                continue;
            }

            if (!class_addMethod(into, fromSEL, intoIMP, intoTypes)) {
                NSLog(@"Could not add method: %c[%@ %@]", plusOrMinus, NSStringFromClass(into), NSStringFromSelector(fromSEL));
            }
                
            if (!class_addMethod(into, intoSEL, fromIMP, fromTypes)) {
                method_setImplementation(intoMethod, fromIMP);
            }

        } else {
            if (!class_addMethod(into, fromSEL, fromIMP, fromTypes)) {
                NSLog(@"Could not add method: %c[%@ %@]", plusOrMinus, NSStringFromClass(into), NSStringFromSelector(fromSEL));
            }
        }
    }
    
    if (methodList) {
        free(methodList);
    }
}


static void SwizzleClass(Class from, Class into)
{
    if (!into) return;
    sSwizzleClass('-', from, into);
    sSwizzleClass('+', object_getClass(from), object_getClass(into));
}


#pragma mark - BCJSONZippedDecoder

@interface _NoZip_BCJSONZippedDecoder : NSObject
@end

@implementation _NoZip_BCJSONZippedDecoder

- (id) _swizzle_copy __attribute__((ns_returns_retained))
{
    id     reader = [(BCJSONZippedDecoder *)self reader];
    NSURL *URL    = [(BCJSONZippedDecoder *)self url];

    BCJSONZippedDecoder *result = [[[self class] alloc] initWithURL:URL];

    if ([reader isKindOfClass:[NoZipReader class]]) {
        [result setReader:reader];
    }

    return self;
}

@end


#pragma mark - MSDocumentReader

@interface _NoZip_MSDocumentReader : NSObject
@end


@implementation _NoZip_MSDocumentReader

+ (id) _swizzle_readerForDocumentAtURL:(NSURL *)URL
{
    NSString *documentPath = [[URL path] stringByAppendingPathComponent:@"document.json"];

    // Check for 'document.json'. If it exists, assume we are a NoZip sketch bundle.
    if ([[NSFileManager defaultManager] fileExistsAtPath:documentPath]) {
        NoZipReader *noZipReader = [[NoZipReader alloc] initWithFileURL:URL];
    
        MSDocumentZippedJSONReader *documentReader = [NSClassFromString(@"MSDocumentZippedJSONReader") alloc];
        documentReader = [documentReader initWithFileURL:URL];
        
        BCJSONZippedDecoder *decoder = [[documentReader unarchiver] zipDecoder];
        [decoder setReader:(id)noZipReader];

        return documentReader;

    // Else, call the default implementation
    } else {
        return [self _swizzle_readerForDocumentAtURL:URL];
    }
}

@end


#pragma mark - MSDocumentWriter

static NSMapTable *sWriterToFileURLMap = nil;

@interface _NoZip_MSDocumentWriter : NSObject
@end


@implementation _NoZip_MSDocumentWriter

- (instancetype) _swizzle_initWithFileURL:(NSURL *)fileURL
{
    id result = [self _swizzle_initWithFileURL:fileURL];

    if (!sWriterToFileURLMap) {
        sWriterToFileURLMap = [NSMapTable weakToStrongObjectsMapTable];
    }

    [sWriterToFileURLMap setObject:fileURL forKey:result];

    return result;
}


- (BOOL) _swizzle_writeDocumentData: (id) documentData
                         isAutosave: (BOOL) isAutosave
                     includePreview: (BOOL) includePreview
                              error: (NSError **) outError
{
    MSJSONZippedArchiver *archiver = [(MSDocumentWriter *)self archiver];

    NSURL *fileURL = [sWriterToFileURLMap objectForKey:self];

    NSDictionary *pluginSettings = [[documentData userInfo] objectForKey:@"com.iccir.SketchNoZip"];
    BOOL disableZip = [[pluginSettings objectForKey:@"disableZip"] boolValue];

    if (disableZip) {
        NoZipWriter *writer = [[NoZipWriter alloc] init];
        [writer open:fileURL error:nil];

        id existingWriter = [archiver zipWriter];
        if ([existingWriter respondsToSelector:@selector(closeZip)]) {
            [existingWriter closeZip];
        }

        [archiver setZipWriter:(id)writer];
    }

    BOOL result = [self _swizzle_writeDocumentData: documentData
                                        isAutosave: isAutosave
                                    includePreview: includePreview
                                             error: outError];

    if (disableZip) {
        NSBundle *bundle = [NSBundle bundleForClass:[_NoZip_MSDocumentWriter class]];

        NSURL *fromURL = [bundle URLForResource:@"HowToOpen" withExtension:@"md"];
        NSURL *toURL   = [fileURL URLByAppendingPathComponent:[fromURL lastPathComponent]];

        [[NSFileManager defaultManager] copyItemAtURL:fromURL toURL:toURL error:nil];
    }
    
    return result;
}


@end


#pragma mark - Entry

__attribute__((constructor)) static void sEntry(void)
{
    SwizzleClass([_NoZip_BCJSONZippedDecoder class], NSClassFromString(@"BCJSONZippedDecoder"));
    SwizzleClass([_NoZip_MSDocumentReader    class], NSClassFromString(@"MSDocumentReader"));
    SwizzleClass([_NoZip_MSDocumentWriter    class], NSClassFromString(@"MSDocumentWriter"));
}

