// SPDX-License-Identifier: MIT
#import <AppKit/NSGlobalPreferenceTransition.h>
#import <AppKit/NSObservableDefaults.h>
#import <AppKit/NSUserInterfaceTheme.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSUserDefaults.h>

@interface PearsDefaultsProbe : NSObject
@property NSUInteger changes;
- (void)changed:(id)sender;
@end
@implementation PearsDefaultsProbe
- (void)changed:(id)sender { (void)sender; self.changes++; }
@end

int main(void)
{
    NSObservableDefaults *defaults = [[NSObservableDefaults alloc]
        initWithSuiteName:@"org.pears.tests.preftransitions"];
    PearsDefaultsProbe *probe = [PearsDefaultsProbe new];
    [defaults addTarget:probe action:@selector(changed:) forKey:@"value"];
    [defaults setObject:@1 forKey:@"value"];
    if (probe.changes != 1)
        return 1;
    NSGlobalPreferenceTransition *transition = [NSGlobalPreferenceTransition transition];
    if (transition == nil || [NSUserInterfaceTheme aquaTheme] == nil)
        return 2;
    return 0;
}
