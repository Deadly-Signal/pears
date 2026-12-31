// SPDX-License-Identifier: MIT
#import "view_render.h"
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#include "view_draw.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

@interface NSView (PearsDirtyRectRendering)
- (NSRect)pearsDirtyRectForDisplay;
@end

static void PearsRenderDiagnostic(const char *message)
{
    const char *enabled = getenv("PEARS_APPKIT_VIEW_DIAGNOSTICS");
    if (enabled == NULL || enabled[0] == '\0' || message == NULL)
        return;
    (void)fprintf(stderr, "AppKit view renderer: %s\n", message);
}

// Keep the complete hierarchy alive and stable across user drawRect: calls.
@interface PearsViewDrawNode : NSObject {
@public
    NSView *view;
    PearsViewDrawNode *first;
    PearsViewDrawNode *next;
    NSRect frame;
    NSRect bounds;
    BOOL flipped;
    BOOL hidden;
    double alpha;
}
@end
@implementation PearsViewDrawNode
@end

static PearsViewDrawNode *snapshot(NSView *view, BOOL ancestorHidden,
                                  NSView *__unsafe_unretained *path,
                                  unsigned int depth)
{
    if (depth == PEARS_VIEW_DRAW_MAX_DEPTH) {
        PearsRenderDiagnostic("hierarchy exceeds traversal depth");
        return nil;
    }
    for (unsigned int index = 0; index < depth; ++index)
        if (path[index] == view) {
            PearsRenderDiagnostic("cyclic view hierarchy");
            return nil;
        }
    path[depth] = view;
    PearsViewDrawNode *node = [PearsViewDrawNode new];
    if (!node)
        return nil;
    node->view = view;
    node->frame = view.frame;
    node->bounds = view.bounds;
    node->flipped = view.isFlipped;
    node->alpha = view.alphaValue;
    node->hidden = ancestorHidden || view.isHidden || node->alpha <= 0.0;
    PearsViewDrawNode *last = nil;
    for (NSView *child in view.subviews) {
        PearsViewDrawNode *entry = snapshot(child, node->hidden, path, depth + 1);
        if (!entry)
            return nil;
        if (last)
            last->next = entry;
        else
            node->first = entry;
        last = entry;
    }
    return node;
}

// Flush layout before taking the immutable geometry snapshot. This traversal
// deliberately does not call displayIfNeeded:, which could re-enter a window
// display while the renderer is already building a frame.
static BOOL flush_layout(NSView *view, NSView *__unsafe_unretained *path,
                         unsigned int depth)
{
    if (depth == PEARS_VIEW_DRAW_MAX_DEPTH)
        return NO;
    for (unsigned int index = 0; index < depth; ++index)
        if (path[index] == view)
            return NO;
    path[depth] = view;
    if (view.needsLayout) {
        [view layout];
        [view setNeedsLayout:NO];
    }
    for (NSView *child in view.subviews)
        if (!flush_layout(child, path, depth + 1))
            return NO;
    return YES;
}

#define PEARS_RENDER_ALPHA_STACK (PEARS_VIEW_DRAW_MAX_DEPTH * 2 + 4)
typedef struct {
    CGContextRef graphics;
    double alpha;
    double stack[PEARS_RENDER_ALPHA_STACK];
    unsigned int depth;
} PearsRenderContext;

static PearsViewDrawNode *node(void *value) { return (__bridge PearsViewDrawNode *)value; }
static void *first_child(void *ctx, void *value)
{ (void)ctx; return node(value)->hidden ? NULL : (__bridge void *)node(value)->first; }
static void *next_sibling(void *ctx, void *value)
{ (void)ctx; return (__bridge void *)node(value)->next; }
static PearsViewRect rect(NSRect r)
{ return (PearsViewRect){r.origin.x, r.origin.y, r.size.width, r.size.height}; }
static PearsViewRect frame(void *ctx, void *value)
{ (void)ctx; return rect(node(value)->frame); }
static PearsViewRect bounds(void *ctx, void *value)
{ (void)ctx; return rect(node(value)->bounds); }
static int is_flipped(void *ctx, void *value)
{ (void)ctx; return node(value)->flipped; }
static int is_hidden(void *ctx, void *value)
{ (void)ctx; return node(value)->hidden; }
static int clips_to_bounds(void *ctx, void *value)
{ (void)ctx; return node(value)->view.clipsToBounds; }
static double alpha(void *ctx, void *value)
{ (void)ctx; return node(value)->alpha; }
static void set_alpha(void *ctx, double value)
{
    PearsRenderContext *render = (PearsRenderContext *)ctx;
    render->alpha *= value;
    CGContextSetAlpha(render->graphics, render->alpha);
}
static PearsViewRect visible_rect(void *ctx, void *value)
{
    (void)ctx;
    return rect(node(value)->view.visibleRect);
}
static int draw(void *ctx, void *value)
{
    (void)ctx;
    PearsViewDrawNode *entry = node(value);
    if (entry->hidden)
        return 0;
    [entry->view displayRectIgnoringOpacity:[entry->view pearsDirtyRectForDisplay]
                                  inContext:nil];
    return 0;
}
static void save(void *ctx)
{
    PearsRenderContext *render = (PearsRenderContext *)ctx;
    CGContextSaveGState(render->graphics);
    if (render->depth < PEARS_RENDER_ALPHA_STACK)
        render->stack[render->depth++] = render->alpha;
}
static void restore(void *ctx)
{
    PearsRenderContext *render = (PearsRenderContext *)ctx;
    CGContextRestoreGState(render->graphics);
    if (render->depth > 0)
        render->alpha = render->stack[--render->depth];
    CGContextSetAlpha(render->graphics, render->alpha);
}
static void clip(void *ctx, PearsViewRect r)
{
    PearsRenderContext *render = (PearsRenderContext *)ctx;
    CGContextClipToRect(render->graphics,
        CGRectMake(r.x, r.y, r.width, r.height));
}
static void transform(void *ctx, PearsViewRect frame, PearsViewRect bounds, int root,
                      int parentFlipped, int viewFlipped)
{
    CGContextRef graphics = ((PearsRenderContext *)ctx)->graphics;
    if (root && viewFlipped) {
        CGContextTranslateCTM(graphics, 0, bounds.height);
        CGContextScaleCTM(graphics, 1, -1);
    } else if (!root) {
        CGContextTranslateCTM(graphics, frame.x,
            frame.y + (parentFlipped != viewFlipped ? frame.height : 0));
        CGContextScaleCTM(graphics, frame.width / bounds.width,
                          (parentFlipped != viewFlipped ? -frame.height : frame.height) /
                              bounds.height);
    }
    CGContextTranslateCTM(graphics, -bounds.x, -bounds.y);
}
int pears_render_view_tree(NSView *root, CGContextRef context)
{
    if (!root || !context)
        return -1;
    NSView *__unsafe_unretained path[PEARS_VIEW_DRAW_MAX_DEPTH];
    if (!flush_layout(root, path, 0)) {
        PearsRenderDiagnostic("layout hierarchy is cyclic or too deep");
        return -1;
    }
    __attribute__((objc_precise_lifetime)) PearsViewDrawNode *tree =
        snapshot(root, NO, path, 0);
    if (!tree) {
        PearsRenderDiagnostic("unable to snapshot view hierarchy");
        return -1;
    }
    const PearsViewDrawOps ops = {
        .first_child = first_child, .next_sibling = next_sibling,
        .frame = frame, .bounds = bounds, .is_flipped = is_flipped,
        .draw = draw, .save = save, .restore = restore,
        .clip = clip, .transform = transform,
        .is_hidden = is_hidden, .visible_rect = visible_rect,
        .alpha = alpha, .set_alpha = set_alpha,
        .clips_to_bounds = clips_to_bounds
    };
    PearsRenderContext render = { context, 1.0, {0.0}, 0 };
    return pears_view_draw(&render, (__bridge void *)tree, &ops);
}
