// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSArray, NSImage, NSURL;
@class NSSharingService;

typedef unsigned long long NSSharingServiceMask;
extern NSString * const NSSharingServiceNameComposeEmail;
extern NSString * const NSSharingServiceNameComposeMessage;
extern NSString * const NSSharingServiceNameCloudSharing;
extern NSString * const NSSharingServiceNameAirDrop;
extern NSString * const NSSharingServiceNameMessages;
extern NSString * const NSSharingServiceNamePostOnFacebook;
extern NSString * const NSSharingServiceNamePostOnTwitter;
extern NSString * const NSSharingServiceNamePostOnSinaWeibo;
extern NSString * const NSSharingServiceNamePostOnTencentWeibo;
extern NSString * const NSSharingServiceNamePostToFlickr;
extern NSString * const NSSharingServiceNameExportVideoOnFlickr;
extern NSString * const NSSharingServiceNamePostImageOnFlickr;
extern NSString * const NSSharingServiceNamePostOnLinkedIn;
extern NSString * const NSSharingServiceNamePostVideoOnFacebook;
extern NSString * const NSSharingServiceNamePostVideoOnTudou;
extern NSString * const NSSharingServiceNamePostVideoOnVimeo;
extern NSString * const NSSharingServiceNamePostVideoOnYouku;
extern NSString * const NSSharingServiceNameExportVideoOnYouTube;
extern NSString * const NSSharingServiceNamePostToVimeo;
extern NSString * const NSSharingServiceNamePostToYouku;
extern NSString * const NSSharingServiceNameUseAsTwitterProfileImage;
extern NSString * const NSSharingServiceNameUseAsFacebookProfileImage;
extern NSString * const NSSharingServiceNameUseAsLinkedInProfileImage;
extern NSString * const NSSharingServiceNameUseAsAccountPicture;
extern NSString * const NSSharingServiceNameUseAsBuddyPicture;
extern NSString * const NSSharingServiceNameAddToSafariReadingList;
extern NSString * const NSSharingServiceNameAddToAperture;
extern NSString * const NSSharingServiceNameAddToIPhoto;
extern NSString * const NSSharingServiceNameAddToPhotos;
extern NSString * const NSSharingServiceNameUseAsDesktopPicture;
extern NSString * const NSSharingServiceNameCopy;

@protocol NSSharingServiceDelegate <NSObject>
@optional
- (void)sharingService:(NSSharingService *)service didShareItems:(NSArray *)items;
- (void)sharingService:(NSSharingService *)service didFailToShareItems:(NSArray *)items error:(id)error;
- (id)sharingService:(NSSharingService *)service sourceWindowForShareItems:(NSArray *)items sharingContentScope:(long long *)scope;
@end

@interface NSSharingService : NSObject {
@private
    id _reserved;
}
+ (NSArray *)sharingServicesForItems:(NSArray *)items;
+ (NSArray *)sharingServicesForItems:(NSArray *)items mask:(NSSharingServiceMask)mask;
+ (NSArray *)sharingServicesForAttributedString:(id)string range:(NSRange)range mask:(NSSharingServiceMask)mask;
+ (instancetype)sharingServiceNamed:(NSString *)name;
+ (void)getSharingServicesForItems:(NSArray *)items completion:(void (^)(NSArray *services))completion;
+ (void)getSharingServicesForItems:(NSArray *)items mask:(NSSharingServiceMask)mask completion:(void (^)(NSArray *services))completion;
+ (void)getSharingServiceNamed:(NSString *)name completion:(void (^)(NSSharingService *service))completion;
- (instancetype)initWithTitle:(NSString *)title image:(NSImage *)image alternateImage:(NSImage *)alternateImage handler:(void (^)(NSArray *items))handler;
- (instancetype)initWithName:(NSString *)name title:(NSString *)title image:(NSImage *)image alternateImage:(NSImage *)alternateImage type:(long long)type handler:(void (^)(NSArray *items))handler;
@property (nonatomic, weak) id<NSSharingServiceDelegate> delegate;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly, retain) NSImage *image;
@property (nonatomic, readonly, retain) NSImage *alternateImage;
@property (nonatomic, copy) NSString *menuItemTitle;
@property (nonatomic, copy) NSArray *recipients;
@property (nonatomic, copy) NSString *subject;
@property (nonatomic, readonly, copy) NSString *messageBody;
@property (nonatomic, readonly, copy) NSURL *permanentLink;
@property (nonatomic, readonly, copy) NSString *accountName;
@property (nonatomic, readonly, copy) NSArray *attachmentFileURLs;
- (BOOL)canPerformWithItems:(NSArray *)items;
- (void)canPerformWithItems:(NSArray *)items completion:(void (^)(BOOL canPerform))completion;
- (void)performWithItems:(NSArray *)items;
- (void)dismissWithCompletion:(void (^)(void))completion;
@end
