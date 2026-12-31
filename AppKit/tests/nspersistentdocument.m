// SPDX-License-Identifier: MIT
#import <AppKit/NSPersistentDocument.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSPersistentDocument *document = [[NSPersistentDocument alloc] init];
    if (document == nil || document.managedObjectContext != nil ||
        document.managedObjectModel != nil)
        return 1;
    [document setManagedObjectContext:nil];
    if (![document persistentStoreTypeForFileType:@"fixture"].length)
        return 2;
    [document close];
    return 0;
}
