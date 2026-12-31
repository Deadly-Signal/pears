// SPDX-License-Identifier: MIT
// Suppression persistence is isolated by an explicit owner identifier.
#import <AppKit/NSAlert.h>
#import <AppKit/NSButton.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSUserDefaults.h>
#import <assert.h>

@interface NSAlert (NSAlertSuppressionTesting)
- (void)alertButtonSelected:(id)button;
@end

@interface AlertSuppressionOwner : NSObject
@property (nonatomic, copy) NSString *alertControllerIdentifier;
@end

@implementation AlertSuppressionOwner
@end

int main(void)
{
    AlertSuppressionOwner *owner = [[AlertSuppressionOwner alloc] init];
    owner.alertControllerIdentifier = @"preferences.confirmation";
    NSAlert *alert = [[NSAlert alloc] init];
    alert.delegate = owner;
    alert.showsSuppressionButton = YES;
    [alert alertButtonSelected:alert.suppressionButton];
    assert(alert.suppressionButton.state != 0);

    NSAlert *restored = [[NSAlert alloc] init];
    restored.delegate = owner;
    restored.showsSuppressionButton = YES;
    assert(restored.suppressionButton.state != 0);
    AlertSuppressionOwner *otherOwner = [[AlertSuppressionOwner alloc] init];
    otherOwner.alertControllerIdentifier = @"preferences.other";
    restored.delegate = otherOwner;
    assert(restored.suppressionButton.state == 0);
    restored.delegate = owner;
    assert(restored.suppressionButton.state != 0);

    NSAlert *unowned = [[NSAlert alloc] init];
    unowned.showsSuppressionButton = YES;
    assert(unowned.suppressionButton.state == 0);
    return 0;
}
