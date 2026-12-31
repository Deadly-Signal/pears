// SPDX-License-Identifier: MIT
#import <AppKit/NSToolTip.h>

@implementation NSToolTip
@synthesize trackingNum;
@synthesize string = _string;

- (id)init {
    return [self initWithView:nil cell:nil owner:nil ownerIsDisplayDelegate:0 data:NULL trackingRect:CGRectZero string:nil];
}
- (id)initWithView:(NSView *)aView cell:(NSCell *)aCell owner:(id)anOwner ownerIsDisplayDelegate:(signed char)delegate data:(void *)data trackingRect:(CGRect)rect string:(NSString *)string {
    self = [super init];
    if (self) {
        view = aView;
        _cell = aCell;
        owner = anOwner;
        ttFlags.ownerIsDisplayDelegate = delegate != 0;
        _weakData = data;
        _trackingRect = rect;
        _string = [string copy];
        trackingNum = 0;
    }
    return self;
}
- (NSString *)description { return [NSString stringWithFormat:@"<NSToolTip %p view=%@ rect=%@>", self, view, NSStringFromRect(_trackingRect)]; }
- (void *)data { return _weakData; }
- (void)setData:(void *)data { _weakData = data; }
- (NSView *)view { return view; }
- (id)owner { return owner; }
- (NSCell *)cell { return _cell; }
- (CGRect)trackingRect { return _trackingRect; }
- (signed char)ownerIsDisplayDelegate { return ttFlags.ownerIsDisplayDelegate; }
- (void)setOwnerIsDisplayDelegate:(signed char)value { ttFlags.ownerIsDisplayDelegate = value != 0; }
- (signed char)fadesOutWhenInactive { return ttFlags.fadesOutWhenInactive; }
- (signed char)isExpansionToolTip { return ttFlags.isExpansionToolTip; }
@end
