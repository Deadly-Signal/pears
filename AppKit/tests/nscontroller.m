// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@interface PearsEditor : NSObject
@property BOOL committed;
- (BOOL)commitEditing;
- (void)discardEditing;
@end
@implementation PearsEditor
- (BOOL)commitEditing { self.committed = YES; return YES; }
- (void)discardEditing { self.committed = NO; }
@end

int main(void)
{
    NSController *controller = [NSController new];
    PearsEditor *editor = [PearsEditor new];
    [controller objectDidBeginEditing:editor];
    if (!controller.isEditing || ![controller commitEditing] ||
        !editor.committed || controller.isEditing)
        return 1;
    [controller objectDidBeginEditing:editor];
    [controller discardEditing];
    return editor.committed ? 2 : 0;
}
