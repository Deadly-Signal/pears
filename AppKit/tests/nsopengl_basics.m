// SPDX-License-Identifier: MIT
// Static API smoke fixture; it does not require an OpenGL runtime.
#import <AppKit/NSOpenGLContext.h>
#import <AppKit/NSOpenGLPixelBuffer.h>
#import <AppKit/NSOpenGLPixelFormat.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSOpenGLPixelFormat *format = [[NSOpenGLPixelFormat alloc] init];
    if (format == nil || [format numberOfVirtualScreens] != 0 ||
        [format CGLPixelFormatObj] != NULL)
        return 1;

    NSOpenGLPixelBuffer *buffer =
        [[NSOpenGLPixelBuffer alloc] initWithCGLPBufferObj:NULL];
    if (buffer == nil || [buffer pixelsWide] != 0 ||
        [buffer pixelsHigh] != 0 || [buffer CGLPBufferObj] != NULL)
        return 2;

    NSOpenGLContext *context =
        [[NSOpenGLContext alloc] initWithFormat:format shareContext:nil];
    if (context == nil || [context view] != nil)
        return 3;
    [context makeCurrentContext];
    [context flushBuffer];
    [context getValues:NULL forParameter:NSOpenGLCPSwapInterval];
    [NSOpenGLContext clearCurrentContext];
    return 0;
}
