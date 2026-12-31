// SPDX-License-Identifier: MIT
#import <AppKit/NSMovie.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSCoder.h>
#import <objc/runtime.h>

static char NSMoviePosterImageKey;

@implementation NSMovie
- (instancetype)init
{
    return [self initWithData:nil];
}
- (instancetype)initWithData:(NSData *)data
{
    self = [super init];
    if (self != nil)
        _data = [data copy];
    return self;
}
- (instancetype)initWithURL:(NSURL *)url byReference:(BOOL)byReference
{
    if (url == nil)
        return nil;
    self = [super init];
    if (self != nil) {
        _URL = [url copy];
        if (!byReference && url.isFileURL)
            _data = [NSData dataWithContentsOfURL:url];
    }
    return self;
}
- (instancetype)initWithMovie:(id)movie
{
    if (movie == nil)
        return nil;
    NSData *movieData = [movie respondsToSelector:@selector(data)] ? [movie data] : nil;
    return [self initWithData:movieData];
}
- (NSURL *)URL { return _URL; }
- (NSData *)data { return _data; }
- (NSImage *)posterImage
{
    NSImage *image = objc_getAssociatedObject(self, &NSMoviePosterImageKey);
    if (image != nil)
        return image;
    if (_data != nil)
        return [[NSImage alloc] initWithData:_data];
    if (_URL != nil && _URL.isFileURL)
        return [[NSImage alloc] initWithContentsOfURL:_URL];
    return nil;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_data forKey:@"NSMovieData"];
    [coder encodeObject:_URL forKey:@"NSMovieURL"];
    [coder encodeObject:objc_getAssociatedObject(self, &NSMoviePosterImageKey)
                 forKey:@"NSMoviePosterImage"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self != nil) {
        _data = [[coder decodeObjectForKey:@"NSMovieData"] copy];
        _URL = [[coder decodeObjectForKey:@"NSMovieURL"] copy];
        id image = [coder decodeObjectForKey:@"NSMoviePosterImage"];
        if (image != nil)
            objc_setAssociatedObject(self, &NSMoviePosterImageKey, image,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (id)QTMovie
{
    // NSMovie retains bytes/URL and can expose a poster image, but cannot
    // vend QTMovie without QTKit (which is not shipped by this runtime).
    return nil;
}
- (void)dealloc
{
    objc_setAssociatedObject(self, &NSMoviePosterImageKey, nil,
                             OBJC_ASSOCIATION_ASSIGN);
}
@end
