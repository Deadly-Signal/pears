// SPDX-License-Identifier: MIT
#import <AppKit/NSSLSTransaction.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>

static char PearsCurrentTransactionKey;
@implementation NSSLSTransaction
// TODO: Add LaunchServices serialization and commit/rollback only after the
// transaction wire format and service endpoint are exposed locally.
+ (instancetype)currentTransaction
{
    NSMutableDictionary *thread = [[NSThread currentThread] threadDictionary];
    NSSLSTransaction *transaction = thread[@"NSSLSTransaction.current"];
    if (transaction == nil) {
        transaction = [self new];
        thread[@"NSSLSTransaction.current"] = transaction;
    }
    return transaction;
}
- (void)entangleHandle:(id)handle
{
    if (handle != nil)
        objc_setAssociatedObject(handle, &PearsCurrentTransactionKey, self, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)entangleContext:(id)context
{
    if (context != nil)
        objc_setAssociatedObject(context, &PearsCurrentTransactionKey, self, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)enqueueSerializedUpdatesUsingBlock:(void (^)(void))block
{
    if (block != nil)
        @synchronized(self) { block(); }
}
@end
