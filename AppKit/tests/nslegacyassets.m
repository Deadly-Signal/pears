// SPDX-License-Identifier: MIT
#import <AppKit/NSMovie.h>
#import <AppKit/NSATSUStyleObject.h>
#import <AppKit/NSAutounbinder.h>
#import <AppKit/NSButtonImageSource.h>

int main(void)
{
    NSMovie *movie = [[NSMovie alloc] init];
    if (movie == nil || movie.URL != nil || movie.data != nil || movie.posterImage != nil)
        return 1;

    NSATSUStyleObject *style = [[NSATSUStyleObject alloc] init];
    if (style == nil || style.style != NULL || ![style isTypeNotExclusive:7])
        return 2;
    [style typeIsNotExclusive:7];
    if ([style isTypeNotExclusive:7])
        return 3;

    NSButtonImageSource *source = [NSButtonImageSource buttonImageSourceWithName:@"missing"];
    NSButtonState state = { 0, 0, 0, 0 };
    if (source == nil || source.imageSize.width != 0.0 ||
        ![source useDisabledEffectForState:state] ||
        [source imageForState:state] != nil)
        return 4;

    NSAutounbinder *unbinder = [[NSAutounbinder alloc] initWithBindingTarget:movie];
    if (unbinder == nil || unbinder.bindingTarget != movie ||
        [unbinder _autounbinder] != unbinder)
        return 5;
    return 0;
}
