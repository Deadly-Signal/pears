// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSString.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMapTable.h>

@class NSCache;
@class NSHMDDevice, NSHMDIOSurfaceSession, NSHMDMetalSession, IOSurface, NSColorSpace, NSError;

@interface NSHMDDisplayLinkInvocation : NSObject
@property (readonly) double timestamp;
@property (readonly) double duration;
@end

@interface NSHMDDisplayLink : NSObject
+ (double)currentTimestamp;
@property signed char executesConcurrently;
@property (readonly, getter=isValid) signed char valid;
- (void)invalidate;
- (void)resume;
- (void)suspend;
@end

@interface NSHMDDevice : NSObject {
@private
    struct _SLSHMD *_hmd;
    struct { long long __sig; signed char __opaque[56]; } _mutex;
    unsigned int _attached : 1;
    unsigned int _acquired : 1;
    unsigned int _awake : 1;
}
+ (NSArray *)devices;
- (instancetype)initWithSLSHMD:(struct _SLSHMD *)hmd;
@property (readonly, getter=isAttached) signed char attached;
@property (readonly, getter=isAvailable) signed char available;
@property (readonly, getter=isAwake) signed char awake;
@property (readonly, copy) NSString *name;
@property (readonly) unsigned long long vendorID;
@property (readonly) unsigned long long productID;
@property (readonly) unsigned long long serialNumber;
@end

@interface NSHMDIOSurfaceDrawable : NSObject {
@private
    NSHMDIOSurfaceSession *_session;
    struct _SLSHMDDrawable *_drawable;
    double _inputTimestamp;
    double _presentedTime;
}
- (instancetype)initWithSession:(NSHMDIOSurfaceSession *)session SLSHMDDrawable:(struct _SLSHMDDrawable *)drawable;
@property (readonly) NSHMDIOSurfaceSession *session;
@property (readonly) IOSurface *IOSurface;
@property double inputTimeStamp;
@property unsigned long long debugSignpost;
@property (readonly) double presentedTime;
- (void)presentAtTimestamp:(double)timestamp;
@end

@interface NSHMDIOSurfaceSession : NSObject {
@private
    NSHMDDevice *_device;
    struct { long long __sig; signed char __opaque[56]; } _mutex;
    struct _SLSHMD *_hmd;
    NSMutableDictionary *_configuration;
}
- (instancetype)initWithDevice:(NSHMDDevice *)device error:(NSError **)error;
@property (readonly) NSHMDDevice *device;
@property (readonly, getter=isValid) signed char valid;
@property CGSize drawableSize;
@property unsigned int drawablePixelFormat;
@property (retain) NSColorSpace *drawableColorSpace;
@property (readonly) CGSize preferredDrawableSize;
@property (readonly) CGSize minDrawableSize;
@property (readonly) CGSize maxDrawableSize;
@property (readonly, copy) NSArray *supportedDrawablePixelFormats;
@property (readonly) unsigned int preferredDrawablePixelFormat;
@property (readonly) unsigned int preferredAcceleratorPort;
- (void)invalidate;
- (signed char)isDrawableAvailable;
- (id)nextDrawable;
- (id)displayLinkWithHandler:(id)handler;
@end

@interface NSHMDMetalSession : NSObject {
@private
    NSHMDIOSurfaceSession *_session;
    struct { long long __sig; signed char __opaque[56]; } _textureMutex;
    NSCache *_strongTextures;
    NSMapTable *_weakTextures;
    unsigned long long _textureUsage;
}
- (instancetype)initWithDevice:(NSHMDDevice *)device error:(NSError **)error;
@property (readonly) NSHMDDevice *device;
@property (readonly, getter=isValid) signed char valid;
@property CGSize drawableSize;
@property unsigned long long drawablePixelFormat;
@property (retain) NSColorSpace *drawableColorSpace;
@property unsigned long long drawableTextureUsage;
@property (readonly) CGSize preferredDrawableSize;
@property (readonly) CGSize minDrawableSize;
@property (readonly) CGSize maxDrawableSize;
@property (readonly, copy) NSArray *supportedDrawablePixelFormats;
@property (readonly) unsigned long long preferredDrawablePixelFormat;
@property (readonly) id metalDevice;
- (void)invalidate;
- (signed char)isDrawableAvailable;
- (id)nextDrawable;
- (id)displayLinkWithHandler:(id)handler;
@end
