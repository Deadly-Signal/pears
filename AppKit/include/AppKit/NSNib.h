// SPDX-License-Identifier: MIT
#ifndef PEARS_APPKIT_NSNIB_H
#define PEARS_APPKIT_NSNIB_H

#import <Foundation/NSObject.h>

@class NSData, NSArray, NSBundle, NSURL, NSString, NSDictionary;

@interface NSNib : NSObject <NSCoding> {
@private
    NSData *_data;
    NSArray *_images;
    NSArray *_sounds;
    NSBundle *_bundle;
    struct { unsigned int _isKeyed:1; unsigned int _inheritsDecodeTimeBundle:1;
             unsigned int _inheritsDecodeTimePath:1; unsigned int _reserved:29; } _flags;
    NSString *_path;
    id _reusableDecoder;
}
- (instancetype)initWithContentsOfURL:(NSURL *)url;
- (instancetype)initWithNibData:(NSData *)data bundle:(NSBundle *)bundle;
- (instancetype)initWithNibNamed:(NSString *)name bundle:(NSBundle *)bundle;
- (BOOL)instantiateWithOwner:(id)owner topLevelObjects:(NSArray **)objects;
- (BOOL)instantiateNibWithOwner:(id)owner topLevelObjects:(NSArray **)objects;
- (BOOL)instantiateNibWithExternalNameTable:(NSDictionary *)table;
- (void)setInheritsDecodeTimeBundlePath:(BOOL)value;
- (BOOL)inheritsDecodeTimeBundlePath;
@end

@interface NSNibConnector : NSObject <NSCoding> {
@private
    __weak id _source;
    __weak id _destination;
    NSString *_label;
}
@property (weak) id source;
@property (weak) id destination;
@property (copy) NSString *label;
- (void)establishConnection;
- (void)teardownConnection;
- (void)instantiateWithObjectInstantiator:(id)instantiator;
- (void)replaceObject:(id)object withObject:(id)replacement;
@end

@interface NSNibOutletConnector : NSNibConnector {
@private NSString *_childControllerCreationSelectorName;
}
@property (copy) NSString *childControllerCreationSelectorName;
@end

@interface NSNibControlConnector : NSNibConnector @end

@interface NSNibBindingConnector : NSNibConnector {
@private
    NSString *_binding;
    NSString *_keyPath;
    NSDictionary *_options;
    struct { unsigned int _hasEstablishedConnection:1; unsigned int _reservedNibBindingConnector:31; } _nibBindingConnectorFlags;
    NSNibBindingConnector *_previousConnector;
}
@property (copy) NSString *binding;
@property (copy) NSString *keyPath;
@property (copy) NSDictionary *options;
- (void)establishConnection;
@end

@interface NSNibAXAttributeConnector : NSObject <NSCoding> {
@private id _destination; NSString *_attributeType; NSString *_attributeValue;
}
@property (copy) NSString *attributeType;
@property (copy) NSString *attributeValue;
- (id)source;
- (void)setSource:(id)source;
- (id)destination;
- (void)setDestination:(id)destination;
- (NSString *)label;
- (void)setLabel:(NSString *)label;
- (void)establishConnection;
@end

@interface NSNibAXRelationshipConnector : NSNibConnector
- (void)establishConnection;
@end

#endif
