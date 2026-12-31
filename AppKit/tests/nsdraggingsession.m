// SPDX-License-Identifier: MIT
#import <AppKit/NSDraggingSession.h>

int main(void)
{
    NSDraggingSession *session = [NSDraggingSession new];
    session.startLocation = NSMakePoint(2.0, 3.0);
    if (!NSEqualPoints(session.draggingLocation, NSMakePoint(2.0, 3.0)))
        return 1;
    session.draggingLocation = NSMakePoint(7.0, 9.0);
    session.draggingFormation = 2;
    session.animatesToStartingPositionsOnCancelOrFail = 1;
    return NSEqualPoints(session.draggingLocation, NSMakePoint(7.0, 9.0)) &&
        session.draggingFormation == 2 &&
        session.animatesToStartingPositionsOnCancelOrFail ? 0 : 2;
}
