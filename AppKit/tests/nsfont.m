// SPDX-License-Identifier: MIT
#import <AppKit/NSFont.h>
#import <Foundation/NSString.h>
#import <assert.h>
#import <math.h>

int main(void)
{
    NSFont *regular = [NSFont systemFontOfSize:13.0];
    assert(regular != nil);
    assert(regular.pointSize == 13.0);
    assert(regular.fontName.length > 0);
    assert(regular.fontDescriptor != nil);
    assert([regular copy] == regular);

    NSFont *sameSize = [NSFont systemFontOfSize:13.0];
    assert(sameSize == regular);
    assert([NSFont systemFontOfSize:15.0] != regular);
    assert([NSFont userFontOfSize:13.0] != nil);

    NSFont *bold = [NSFont boldSystemFontOfSize:13.0];
    assert(bold != nil && bold.pointSize == 13.0);
    assert([NSFont monospacedSystemFontOfSize:13.0 weight:0.0] != nil);

    NSFont *named = [NSFont fontWithName:@"Helvetica" size:11.0];
    assert(named != nil && named.pointSize == 11.0);
    assert([NSFont fontWithName:nil size:11.0] == nil);
    assert([NSFont fontWithName:@"Pears-Definitely-Missing-Font-Name" size:11.0] == nil);
    assert([NSFont systemFontOfSize:NAN].pointSize == 12.0);
    return 0;
}
