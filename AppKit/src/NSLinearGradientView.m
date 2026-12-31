// SPDX-License-Identifier: MIT
#import <AppKit/NSLinearGradientView.h>
#import <AppKit/NSGradient.h>
#import <AppKit/NSGraphicsContext.h>

@implementation NSLinearGradientView
- (NSGradient *)gradient { return gradient; }
- (void)setGradient:(NSGradient *)value { if (gradient != value) { gradient = value; [self setNeedsDisplay:YES]; } }
- (NSLayoutPoint *)gradientStartPoint { return gradientStartPoint; }
- (void)setGradientStartPoint:(NSLayoutPoint *)value { gradientStartPoint = value; [self setNeedsDisplay:YES]; }
- (NSLayoutPoint *)gradientEndPoint { return gradientEndPoint; }
- (void)setGradientEndPoint:(NSLayoutPoint *)value { gradientEndPoint = value; [self setNeedsDisplay:YES]; }
- (double)speed { return speed; }
- (void)setSpeed:(double)value { speed = value; }
- (double)offset { return offset; }
- (void)setOffset:(double)value { offset = value; [self setNeedsDisplay:YES]; }
- (unsigned long long)startEdgeMode { return startEdgeMode; }
- (void)setStartEdgeMode:(unsigned long long)value { startEdgeMode = value; }
- (unsigned long long)endEdgeMode { return endEdgeMode; }
- (void)setEndEdgeMode:(unsigned long long)value { endEdgeMode = value; }
- (NSPoint)normalizedGradientStartPoint { return _effectiveGradientStartPoint; }
- (void)setNormalizedGradientStartPoint:(NSPoint)value { _effectiveGradientStartPoint = value; [self setNeedsDisplay:YES]; }
- (NSPoint)normalizedGradientEndPoint { return _effectiveGradientEndPoint; }
- (void)setNormalizedGradientEndPoint:(NSPoint)value { _effectiveGradientEndPoint = value; [self setNeedsDisplay:YES]; }
- (float)normalizedPointHoldingPriority { return normalizedPointHoldingPriority; }
- (void)setNormalizedPointHoldingPriority:(float)value { normalizedPointHoldingPriority = value; }
- (void)drawRect:(NSRect)rect
{
    (void)rect;
    if (gradient == nil) return;
    NSPoint start = NSMakePoint(self.bounds.origin.x + _effectiveGradientStartPoint.x * self.bounds.size.width,
                               self.bounds.origin.y + _effectiveGradientStartPoint.y * self.bounds.size.height);
    NSPoint end = NSMakePoint(self.bounds.origin.x + _effectiveGradientEndPoint.x * self.bounds.size.width,
                             self.bounds.origin.y + _effectiveGradientEndPoint.y * self.bounds.size.height);
    [gradient drawFromPoint:start toPoint:end options:0];
}
@end
