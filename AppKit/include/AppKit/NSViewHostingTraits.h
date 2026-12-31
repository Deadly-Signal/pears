// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@class NSAppearance, NSAffineTransform;
@interface NSViewHostingTraits : NSObject <NSCopying> {
@private NSRect _hostingBounds;
@private NSAppearance *_appearance;
@private long long _layoutDirection;
@private NSAffineTransform *_screenTransform;
@private double _displayScale;
@private signed char _appearsKey;
@private signed char _flipped;
@private signed char _visible;
}
@property NSRect hostingBounds;
@property (retain) NSAppearance *appearance;
@property long long layoutDirection;
@property (copy) NSAffineTransform *screenTransform;
@property double displayScale;
@property signed char appearsKey;
@property (getter=isFlipped) signed char flipped;
@property (getter=isVisible) signed char visible;
@end
