// SPDX-License-Identifier: MIT
// Link-time fixture: NSFont is provided by the UIFoundation reexport.
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@interface NSFont : NSObject
+ (instancetype)systemFontOfSize:(CGFloat)size;
@property (nonatomic, readonly) CGFloat pointSize;
@end

int main(void)
{
    NSFont *font = [NSFont systemFontOfSize:13.0];
    return font == nil || font.pointSize != 13.0;
}
