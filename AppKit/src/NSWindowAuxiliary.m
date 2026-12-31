// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowAuxiliary.h>
#import <Foundation/NSString.h>

@implementation NSWindowAuxiliary
- (NSString *)userInterfaceItemIdentifier { return _userInterfaceItemIdentifier; }
- (void)setUserInterfaceItemIdentifier:(NSString *)identifier
{
    if (_userInterfaceItemIdentifier != identifier)
        _userInterfaceItemIdentifier = [identifier copy];
}
- (NSDockTile *)dockTile { return dockTile; }
- (void)setDockTile:(NSDockTile *)tile { dockTile = tile; }
- (id)undoManager { return undoManager; }
- (void)setUndoManager:(id)value { undoManager = value; }
- (NSWindow *)docWindow { return docWindow; }
- (void)setDocWindow:(NSWindow *)window { docWindow = window; }
@end
