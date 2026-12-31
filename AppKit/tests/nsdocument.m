// SPDX-License-Identifier: MIT
// Host-link fixture for NSDocument lifecycle and subclass hooks.
#import <AppKit/NSDocument.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSError.h>

@interface DocumentFixture : NSDocument
@property (copy) NSData *payload;
@end

@implementation DocumentFixture
+ (NSArray *)readableTypes { return @[ @"fixture" ]; }
+ (NSArray *)writableTypes { return @[ @"fixture" ]; }
- (NSData *)dataOfType:(NSString *)typeName error:(NSError **)error
{
    (void)typeName;
    if (error != NULL)
        *error = nil;
    return self.payload;
}
- (BOOL)readFromURL:(NSURL *)url ofType:(NSString *)typeName error:(NSError **)error
{
    (void)typeName;
    self.payload = [NSData dataWithContentsOfURL:url options:0 error:error];
    return self.payload != nil;
}
@end

int main(void)
{
    DocumentFixture *document = [[DocumentFixture alloc] init];
    if (document == nil || document.isDocumentEdited || document.fileName != nil)
        return 1;
    [document updateChangeCount:NSChangeDone];
    if (!document.isDocumentEdited)
        return 2;
    [document updateChangeCount:NSChangeCleared];
    if (document.isDocumentEdited)
        return 3;
    [document close];
    return 0;
}
