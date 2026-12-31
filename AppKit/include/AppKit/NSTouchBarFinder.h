// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSMapTable;
@protocol NSTouchBarProviderContainer <NSObject>
@optional
- (id)touchBar;
- (id)parentTouchBarProvider;
@end
@protocol NSTouchBarFinderObserver <NSObject>
@optional
- (void)touchBarFinderDidFindTouchBar:(id)bar;
@end
@interface NSTouchBarFinder : NSObject {
    id<NSTouchBarProviderContainer> _rootProviderContainer;
    id<NSTouchBarFinderObserver> _observer;
    NSMapTable *_observationsByProvider;
}
- (instancetype)initWithRootProviderContainer:(id)container observer:(id)observer;
- (void)invalidate;
@end
