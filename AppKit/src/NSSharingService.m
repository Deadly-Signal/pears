// SPDX-License-Identifier: MIT
#import <AppKit/NSSharingService.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSException.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <stdlib.h>

NSString * const NSSharingServiceNameComposeEmail = @"com.apple.share.Mail.compose";
NSString * const NSSharingServiceNameComposeMessage = @"com.apple.share.Messages.compose";
NSString * const NSSharingServiceNameCloudSharing = @"com.apple.share.CloudSharing";
NSString * const NSSharingServiceNameAirDrop = @"com.apple.share.AirDrop.send";
NSString * const NSSharingServiceNameMessages = @"com.apple.share.Messages.compose";
NSString * const NSSharingServiceNamePostOnFacebook = @"com.apple.share.Facebook.post";
NSString * const NSSharingServiceNamePostOnTwitter = @"com.apple.share.Twitter.post";
NSString * const NSSharingServiceNamePostOnSinaWeibo = @"com.apple.share.SinaWeibo.post";
NSString * const NSSharingServiceNamePostOnTencentWeibo = @"com.apple.share.TencentWeibo.post";
NSString * const NSSharingServiceNamePostToFlickr = @"com.apple.share.Flickr.post";
NSString * const NSSharingServiceNameExportVideoOnFlickr = @"com.apple.share.Video.upload-Flickr";
NSString * const NSSharingServiceNamePostImageOnFlickr = @"com.apple.share.Flickr.post";
NSString * const NSSharingServiceNamePostOnLinkedIn = @"com.apple.share.LinkedIn.post";
NSString * const NSSharingServiceNamePostVideoOnFacebook = @"com.apple.share.Video.upload-Facebook";
NSString * const NSSharingServiceNamePostVideoOnTudou = @"com.apple.share.Video.upload-Tudou";
NSString * const NSSharingServiceNamePostVideoOnVimeo = @"com.apple.share.Video.upload-Vimeo";
NSString * const NSSharingServiceNamePostVideoOnYouku = @"com.apple.share.Video.upload-Youku";
NSString * const NSSharingServiceNameExportVideoOnYouTube = @"com.apple.share.Video.upload-YouTube";
NSString * const NSSharingServiceNamePostToVimeo = @"com.apple.share.Video.upload-Vimeo";
NSString * const NSSharingServiceNamePostToYouku = @"com.apple.share.Video.upload-Youku";
NSString * const NSSharingServiceNameUseAsTwitterProfileImage = @"com.apple.share.Twitter.set-profile-image";
NSString * const NSSharingServiceNameUseAsFacebookProfileImage = @"com.apple.share.Facebook.set-profile-image";
NSString * const NSSharingServiceNameUseAsLinkedInProfileImage = @"com.apple.share.LinkedIn.set-profile-image";
NSString * const NSSharingServiceNameUseAsAccountPicture = @"com.apple.share.System.set-account-picture";
NSString * const NSSharingServiceNameUseAsBuddyPicture = @"com.apple.share.System.set-buddy-picture";
NSString * const NSSharingServiceNameAddToSafariReadingList = @"com.apple.share.System.add-to-safari-reading-list";
NSString * const NSSharingServiceNameAddToAperture = @"com.apple.share.System.add-to-aperture";
NSString * const NSSharingServiceNameAddToIPhoto = @"com.apple.share.System.add-to-iphoto";
NSString * const NSSharingServiceNameAddToPhotos = @"com.apple.share.System.add-to-photos";
NSString * const NSSharingServiceNameUseAsDesktopPicture = @"com.apple.share.System.set-desktop-image";
NSString * const NSSharingServiceNameCopy = @"com.apple.share.System.CopyToPasteboard";

typedef struct {
    __weak id delegate;
    NSString *name;
    NSString *title;
    id image;
    id alternateImage;
    NSString *menuTitle;
    NSArray *recipients;
    NSString *subject;
    NSString *body;
    NSURL *link;
    NSString *account;
    NSArray *attachments;
    void (^handler)(NSArray *);
    long long type;
} PearsSharingServiceState;
static char PearsSharingServiceStateKey;

static PearsSharingServiceState *PearsSharingState(NSSharingService *service, BOOL create)
{
    id holder = objc_getAssociatedObject(service, &PearsSharingServiceStateKey);
    PearsSharingServiceState *state = holder == nil ? NULL :
        (PearsSharingServiceState *)[(NSValue *)holder pointerValue];
    if (state == NULL && create) {
        state = calloc(1, sizeof(*state));
        if (state != NULL)
            objc_setAssociatedObject(service, &PearsSharingServiceStateKey, [NSValue valueWithPointer:state], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static id PearsSharingUnwrapItem(id item)
{
    if ([item respondsToSelector:@selector(item)]) {
        id (*getItem)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
        id value = getItem(item, @selector(item));
        return value ?: item;
    }
    return item;
}

static BOOL PearsSharingItemsHaveKind(NSArray *items, Class kind)
{
    for (id candidate in items) {
        id item = PearsSharingUnwrapItem(candidate);
        if (item != nil && [item isKindOfClass:kind])
            return YES;
    }
    return NO;
}

@implementation NSSharingService

- (instancetype)init
{
    self = [super init];
    if (self != nil)
        (void)PearsSharingState(self, YES);
    return self;
}

- (instancetype)initWithTitle:(NSString *)title image:(id)image alternateImage:(id)alternateImage handler:(void (^)(NSArray *))handler
{
    return [self initWithName:nil title:title image:image alternateImage:alternateImage type:0 handler:handler];
}

- (instancetype)initWithName:(NSString *)name title:(NSString *)title image:(id)image alternateImage:(id)alternateImage type:(long long)type handler:(void (^)(NSArray *))handler
{
    self = [self init];
    if (self != nil) {
        PearsSharingServiceState *state = PearsSharingState(self, YES);
        state->name = [name copy];
        state->title = [title copy];
        state->image = image;
        state->alternateImage = alternateImage;
        state->type = type;
        state->handler = [handler copy];
    }
    return self;
}

- (id)delegate { return PearsSharingState(self, YES)->delegate; }
- (void)setDelegate:(id)value { PearsSharingState(self, YES)->delegate = value; }
- (NSString *)name { return PearsSharingState(self, YES)->name; }
- (NSString *)title { return PearsSharingState(self, YES)->title ?: @""; }
- (id)image { return PearsSharingState(self, YES)->image; }
- (id)alternateImage { return PearsSharingState(self, YES)->alternateImage; }
- (NSString *)menuItemTitle { PearsSharingServiceState *s = PearsSharingState(self, YES); return s->menuTitle ?: s->title; }
- (void)setMenuItemTitle:(NSString *)v { PearsSharingState(self, YES)->menuTitle = [v copy]; }
- (NSArray *)recipients { return PearsSharingState(self, YES)->recipients; }
- (void)setRecipients:(NSArray *)v { PearsSharingState(self, YES)->recipients = [v copy]; }
- (NSString *)subject { return PearsSharingState(self, YES)->subject; }
- (void)setSubject:(NSString *)v { PearsSharingState(self, YES)->subject = [v copy]; }
- (NSString *)messageBody { return PearsSharingState(self, YES)->body; }
- (NSURL *)permanentLink { return PearsSharingState(self, YES)->link; }
- (NSString *)accountName { return PearsSharingState(self, YES)->account; }
- (NSArray *)attachmentFileURLs { return PearsSharingState(self, YES)->attachments; }

- (BOOL)canPerformWithItems:(NSArray *)items
{
    PearsSharingServiceState *state = PearsSharingState(self, YES);
    if (items.count == 0)
        return NO;
    if (state->handler != nil)
        return YES;
    if (state->name == nil)
        return NO;

    BOOL hasURL = PearsSharingItemsHaveKind(items, [NSURL class]);
    if ([state->name isEqualToString:NSSharingServiceNameAddToSafariReadingList])
        return hasURL;
    if ([state->name isEqualToString:NSSharingServiceNameComposeEmail] ||
        [state->name isEqualToString:NSSharingServiceNameComposeMessage] ||
        [state->name isEqualToString:NSSharingServiceNameCloudSharing] ||
        [state->name isEqualToString:NSSharingServiceNameAirDrop] ||
        [state->name isEqualToString:NSSharingServiceNameCopy])
        return YES;
    // Social and upload services require an installed provider/transport. Do
    // not advertise them based on a name alone in this provider-free build.
    return NO;
}

- (void)canPerformWithItems:(NSArray *)items completion:(void (^)(BOOL))completion
{
    if (completion != nil)
        completion([self canPerformWithItems:items]);
}

- (void)performWithItems:(NSArray *)items
{
    PearsSharingServiceState *state = PearsSharingState(self, YES);
    id delegate = state->delegate;
    if (![self canPerformWithItems:items]) {
        if ([delegate respondsToSelector:@selector(sharingService:didFailToShareItems:error:)])
            [delegate sharingService:self didFailToShareItems:items error:nil];
        return;
    }
    @try {
        if (state->handler != nil)
            state->handler(items);
        if ([delegate respondsToSelector:@selector(sharingService:didShareItems:)])
            [delegate sharingService:self didShareItems:items];
    } @catch (id error) {
        if ([delegate respondsToSelector:@selector(sharingService:didFailToShareItems:error:)])
            [delegate sharingService:self didFailToShareItems:items error:error];
    }
}

- (void)dismissWithCompletion:(void (^)(void))completion { if (completion != nil) completion(); }

+ (instancetype)sharingServiceNamed:(NSString *)name
{
    if (name.length == 0)
        return nil;
    NSArray *known = @[
        NSSharingServiceNameComposeEmail, NSSharingServiceNameAirDrop,
        NSSharingServiceNameComposeMessage, NSSharingServiceNameCloudSharing,
        NSSharingServiceNamePostOnFacebook,
        NSSharingServiceNamePostOnTwitter, NSSharingServiceNamePostOnSinaWeibo,
        NSSharingServiceNamePostOnTencentWeibo, NSSharingServiceNamePostToFlickr,
        NSSharingServiceNameExportVideoOnFlickr, NSSharingServiceNamePostImageOnFlickr,
        NSSharingServiceNamePostOnLinkedIn, NSSharingServiceNamePostVideoOnFacebook,
        NSSharingServiceNamePostVideoOnTudou, NSSharingServiceNamePostVideoOnVimeo,
        NSSharingServiceNamePostVideoOnYouku, NSSharingServiceNameExportVideoOnYouTube,
        NSSharingServiceNamePostToVimeo, NSSharingServiceNamePostToYouku,
        NSSharingServiceNameUseAsTwitterProfileImage,
        NSSharingServiceNameUseAsFacebookProfileImage,
        NSSharingServiceNameUseAsLinkedInProfileImage,
        NSSharingServiceNameUseAsAccountPicture, NSSharingServiceNameUseAsBuddyPicture,
        NSSharingServiceNameAddToSafariReadingList, NSSharingServiceNameAddToAperture,
        NSSharingServiceNameAddToIPhoto, NSSharingServiceNameAddToPhotos,
        NSSharingServiceNameUseAsDesktopPicture, NSSharingServiceNameCopy
    ];
    if (![known containsObject:name])
        return nil;
    return [[self alloc] initWithName:name title:name image:nil alternateImage:nil type:0 handler:nil];
}

+ (NSArray *)sharingServicesForItems:(NSArray *)items
{
    if (items.count == 0)
        return @[];
    NSArray *names = @[NSSharingServiceNameComposeEmail, NSSharingServiceNameAirDrop,
        NSSharingServiceNameMessages, NSSharingServiceNameCopy,
        NSSharingServiceNameAddToSafariReadingList];
    NSMutableArray *services = [NSMutableArray array];
    for (NSString *name in names) {
        NSSharingService *service = [self sharingServiceNamed:name];
        if ([service canPerformWithItems:items])
            [services addObject:service];
    }
    return services;
}
+ (NSArray *)sharingServicesForItems:(NSArray *)items mask:(NSSharingServiceMask)mask
{
    (void)mask;
    return [self sharingServicesForItems:items];
}
+ (NSArray *)sharingServicesForAttributedString:(id)string range:(NSRange)range mask:(NSSharingServiceMask)mask { (void)range; (void)mask; return string == nil ? @[] : [self sharingServicesForItems:@[string]]; }
+ (void)getSharingServicesForItems:(NSArray *)items completion:(void (^)(NSArray *))completion { if (completion != nil) completion([self sharingServicesForItems:items]); }
+ (void)getSharingServicesForItems:(NSArray *)items mask:(NSSharingServiceMask)mask completion:(void (^)(NSArray *))completion { if (completion != nil) completion([self sharingServicesForItems:items mask:mask]); }
+ (void)getSharingServiceNamed:(NSString *)name completion:(void (^)(NSSharingService *))completion { if (completion != nil) completion([self sharingServiceNamed:name]); }
@end
