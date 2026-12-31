// SPDX-License-Identifier: MIT
#import <AppKit/NSInputContextHistory.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSSet.h>
#import <objc/runtime.h>

static char NSInputContextHistoryStateKey;
static NSMutableDictionary *NSHistoryState(id object, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(object, &NSInputContextHistoryStateKey);
    if (!state && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(object, &NSInputContextHistoryStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSInputContextHistory
+ (id)inputContextHistoryWithTIInputContextHistory:(id)history
{
    NSInputContextHistory *wrapper = [[self alloc] init];
    wrapper->_tiInputContextHistory = history;
    return wrapper;
}
- (instancetype)initWithInputContextHistory:(id)history
{
    self = [super init];
    if (self) _tiInputContextHistory = history;
    return self;
}
- (instancetype)initWithRecipientIdentifiers:(id)identifiers
{
    return [self initWithRecipientIdentifiers:identifiers senderIdentifiers:nil];
}
- (instancetype)initWithRecipientIdentifiers:(id)recipients senderIdentifiers:(id)senders
{
    self = [super init];
    if (self) { NSHistoryState(self, YES)[@"recipients"] = recipients ?: [NSSet set]; NSHistoryState(self, YES)[@"senders"] = senders ?: [NSSet set]; }
    return self;
}
- (instancetype)initWithThreadIdentifier:(id)identifier participantsIDtoNamesMap:(id)map firstPersonIDs:(id)ids primaryRecipients:(id)primary secondaryRecipients:(id)secondary infoDict:(id)info
{
    self = [self initWithRecipientIdentifiers:primary senderIdentifiers:ids];
    if (self) { NSMutableDictionary *s = NSHistoryState(self, YES); s[@"thread"] = identifier ?: [NSNull null]; s[@"names"] = map ?: @{}; s[@"secondary"] = secondary ?: [NSSet set]; s[@"info"] = info ?: @{}; }
    return self;
}
- (id)tiInputContextHistory { return _tiInputContextHistory; }
- (NSSet *)senderIdentifiers { return NSHistoryState(self, NO)[@"senders"] ?: [NSSet set]; }
- (NSSet *)recipientIdentifiers { return NSHistoryState(self, NO)[@"recipients"] ?: [NSSet set]; }
- (NSSet *)recipientNames { return NSHistoryState(self, NO)[@"recipientNames"] ?: [NSSet set]; }
- (void)addEntry:(id)entry
{
    NSMutableDictionary *s = NSHistoryState(self, YES);
    NSMutableArray *entries = s[@"entries"];
    if (!entries) s[@"entries"] = entries = [NSMutableArray array];
    if (entry) [entries addObject:entry];
}
- (void)addNewParticipantWithIdentifier:(id)identifier name:(id)name
{
    NSMutableDictionary *s = NSHistoryState(self, YES);
    NSMutableSet *senders = [self.senderIdentifiers mutableCopy];
    if (identifier) [senders addObject:identifier];
    s[@"senders"] = senders;
    NSMutableSet *names = [self.recipientNames mutableCopy];
    if (name) [names addObject:name];
    s[@"recipientNames"] = names;
}
- (void)addTextEntry:(id)entry timestamp:(id)timestamp senderIdentifier:(id)sender
{
    [self addTextEntry:entry timestamp:timestamp senderIdentifier:sender entryIdentifier:nil];
}
- (void)addTextEntry:(id)entry timestamp:(id)timestamp senderIdentifier:(id)sender entryIdentifier:(id)identifier
{
    [self addEntry:@{@"text": entry ?: @"", @"timestamp": timestamp ?: [NSNull null], @"sender": sender ?: [NSNull null], @"identifier": identifier ?: [NSNull null]}];
}
- (void)didFinishAddingEntriesToInputContextHistory {}
- (void)updateRecipientNames:(id)names
{
    NSHistoryState(self, YES)[@"recipientNames"] = [names isKindOfClass:[NSSet class]] ? names : [NSSet setWithArray:names ?: @[]];
}
- (BOOL)isEqual:(id)object { return self == object || ( [object isKindOfClass:[self class]] && _tiInputContextHistory == [object tiInputContextHistory] && [self.senderIdentifiers isEqual:[object senderIdentifiers]] && [self.recipientIdentifiers isEqual:[object recipientIdentifiers]] ); }
@end
