// SPDX-License-Identifier: MIT
#import <AppKit/NSViewController.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSException.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSViewController (PearsAppearanceCallbacks)
- (void)viewWillAppear;
- (void)viewWillDisappear;
- (void)viewDidAppear;
- (void)viewDidDisappear;
@end

static char PearsViewControllerChildrenKey;
static char PearsViewControllerPreferredContentSizeKey;
static char PearsViewControllerPresentingControllerKey;
static char PearsViewControllerPresentedControllersKey;
static char PearsViewControllerPresentationAnimatorKey;
static char PearsViewControllerDidLoadViewKey;
static char PearsViewControllerLoadingViewKey;
static char PearsViewControllerAppearanceTransitionKey;
static char PearsViewControllerAttachedKey;
static char PearsViewControllerStoryboardKey;
static NSMapTable *PearsViewControllerParents;
static IMP PearsOriginalViewDidMoveToWindow;

static void PearsViewDidMoveToWindow(id view, SEL selector)
{
    ((void (*)(id, SEL))PearsOriginalViewDidMoveToWindow)(view, selector);
    NSViewController *controller =
        objc_getAssociatedObject(view, &PearsViewControllerAttachedKey);
    if (controller == nil)
        return;
    BOOL attached = [view window] != nil;
    NSNumber *wasAttached = objc_getAssociatedObject(
        controller, &PearsViewControllerAttachedKey);
    BOOL previous = wasAttached != nil && wasAttached.boolValue;
    if (previous == attached)
        return;
    objc_setAssociatedObject(controller, &PearsViewControllerAttachedKey,
                             @(attached), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [controller beginAppearanceTransition:attached];
    [controller endAppearanceTransition];
}

static void PearsInstallViewWindowCallback(void)
{
    static BOOL installed;
    @synchronized ([NSView class]) {
        if (installed)
            return;
        installed = YES;
        Method method = class_getInstanceMethod([NSView class],
            sel_registerName("viewDidMoveToWindow"));
        if (method == NULL)
            return;
        PearsOriginalViewDidMoveToWindow = method_getImplementation(method);
        method_setImplementation(method, (IMP)PearsViewDidMoveToWindow);
    }
}

@interface PearsViewControllerSizeBox : NSObject
@property (nonatomic) NSSize size;
@end

@implementation PearsViewControllerSizeBox
@end

static NSMapTable *PearsControllerParentMap(void)
{
    @synchronized ([NSViewController class]) {
        if (PearsViewControllerParents == nil)
            PearsViewControllerParents = [NSMapTable weakToWeakObjectsMapTable];
        return PearsViewControllerParents;
    }
}

static NSMutableArray *PearsControllerMutableChildren(NSViewController *controller,
                                                       BOOL create)
{
    @synchronized (controller) {
        NSMutableArray *children = objc_getAssociatedObject(
            controller, &PearsViewControllerChildrenKey);
        if (children == nil && create) {
            children = [[NSMutableArray alloc] init];
            objc_setAssociatedObject(controller, &PearsViewControllerChildrenKey,
                                     children, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return children;
    }
}

@implementation NSViewController

- (NSViewController *)parentViewController
{
    NSMapTable *parents = PearsControllerParentMap();
    @synchronized (parents) {
        return [parents objectForKey:self];
    }
}

- (NSArray<NSViewController *> *)childViewControllers
{
    NSMutableArray *children = PearsControllerMutableChildren(self, NO);
    @synchronized (self) {
        return children == nil ? @[] : [children copy];
    }
}

- (void)willMoveToParentViewController:(NSViewController *)parent
{
    (void)parent;
}

- (void)didMoveToParentViewController:(NSViewController *)parent
{
    (void)parent;
}

- (void)addChildViewController:(NSViewController *)child
{
    NSMutableArray *children = PearsControllerMutableChildren(self, YES);
    NSUInteger index;
    @synchronized (self) {
        index = children.count;
    }
    [self insertChildViewController:child atIndex:(NSInteger)index];
}

- (void)insertChildViewController:(NSViewController *)child atIndex:(NSInteger)index
{
    if (child == nil || child == self ||
        ![child isKindOfClass:[NSViewController class]])
        return;

    NSMutableArray *children = PearsControllerMutableChildren(self, YES);
    @synchronized (self) {
        if (index < 0 || (NSUInteger)index > children.count)
            return;
    }

    // Attaching an ancestor would make responder/controller traversal cyclic.
    for (NSViewController *ancestor = self; ancestor != nil;
         ancestor = ancestor.parentViewController) {
        if (ancestor == child)
            return;
    }

    NSViewController *oldParent = child.parentViewController;
    if (oldParent == self) {
        NSUInteger oldIndex;
        @synchronized (self) {
            oldIndex = [children indexOfObjectIdenticalTo:child];
        }
        if (oldIndex != NSNotFound)
            [self moveChildViewControllerAtIndex:(NSInteger)oldIndex toIndex:index];
        return;
    }
    if (oldParent != nil)
        [child removeFromParentViewController];

    [child willMoveToParentViewController:self];
    @synchronized (self) {
        NSUInteger insertionIndex = (NSUInteger)index;
        if (insertionIndex > children.count)
            insertionIndex = children.count;
        [children insertObject:child atIndex:insertionIndex];
    }
    NSMapTable *parents = PearsControllerParentMap();
    @synchronized (parents) {
        [parents setObject:self forKey:child];
    }
    [child didMoveToParentViewController:self];
}

- (void)moveChildViewControllerAtIndex:(NSInteger)index toIndex:(NSInteger)newIndex
{
    NSMutableArray *children = PearsControllerMutableChildren(self, NO);
    @synchronized (self) {
        NSUInteger count = children.count;
        if (index < 0 || newIndex < 0 || (NSUInteger)index >= count ||
            (NSUInteger)newIndex >= count || index == newIndex)
            return;
        id child = children[(NSUInteger)index];
        NSUInteger destinationIndex = (NSUInteger)newIndex;
        [children removeObjectAtIndex:(NSUInteger)index];
        [children insertObject:child atIndex:destinationIndex];
    }
}

- (void)removeChildViewControllerAtIndex:(NSInteger)index
{
    NSMutableArray *children = PearsControllerMutableChildren(self, NO);
    NSViewController *child = nil;
    @synchronized (self) {
        if (index < 0 || (NSUInteger)index >= children.count)
            return;
        child = children[(NSUInteger)index];
    }
    [child willMoveToParentViewController:nil];
    @synchronized (self) {
        NSUInteger currentIndex = [children indexOfObjectIdenticalTo:child];
        if (currentIndex != NSNotFound)
            [children removeObjectAtIndex:currentIndex];
    }
    NSMapTable *parents = PearsControllerParentMap();
    @synchronized (parents) {
        if ([parents objectForKey:child] == self)
            [parents removeObjectForKey:child];
    }
    [child didMoveToParentViewController:nil];
}

- (void)removeFromParentViewController
{
    NSViewController *parent = self.parentViewController;
    if (parent == nil)
        return;
    NSArray<NSViewController *> *siblings = parent.childViewControllers;
    NSUInteger index = [siblings indexOfObjectIdenticalTo:self];
    if (index != NSNotFound)
        [parent removeChildViewControllerAtIndex:(NSInteger)index];
}

- (void)setChildViewControllers:(NSArray<NSViewController *> *)controllers
{
    NSArray *requested = [controllers isKindOfClass:[NSArray class]] ?
        [controllers copy] : @[];
    for (NSViewController *child in self.childViewControllers)
        [child removeFromParentViewController];
    for (id child in requested)
        if ([child isKindOfClass:[NSViewController class]])
            [self addChildViewController:child];
}

- (instancetype)init
{
    return [self initWithNibName:nil bundle:nil];
}

- (instancetype)initWithNibName:(NSString *)nibName bundle:(NSBundle *)nibBundle
{
    self = [super init];
    if (self != nil) {
        _nibName = [nibName copy];
        _nibBundle = nibBundle;
    }
    return self;
}

- (id)representedObject { return _representedObject; }
- (void)setRepresentedObject:(id)object { _representedObject = object; }

- (NSString *)nibName { return _nibName; }
- (NSBundle *)nibBundle { return _nibBundle; }

- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)title { _title = [title copy]; }

- (NSView *)view
{
    if (view == nil)
        [self loadViewIfNeeded];
    return view;
}

- (void)setView:(NSView *)newView
{
    if (view == newView)
        return;
    if (view != nil)
        objc_setAssociatedObject(view, &PearsViewControllerAttachedKey, nil,
                                 OBJC_ASSOCIATION_ASSIGN);
    view = newView;
    if (view != nil) {
        PearsInstallViewWindowCallback();
        objc_setAssociatedObject(view, &PearsViewControllerAttachedKey, self,
                                 OBJC_ASSOCIATION_ASSIGN);
        BOOL attached = [view window] != nil;
        NSNumber *wasAttached = objc_getAssociatedObject(
            self, &PearsViewControllerAttachedKey);
        BOOL previous = wasAttached != nil && wasAttached.boolValue;
        objc_setAssociatedObject(self, &PearsViewControllerAttachedKey,
                                 @(attached), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (attached && !previous) {
            [self beginAppearanceTransition:YES];
            [self endAppearanceTransition];
        }
    } else {
        NSNumber *wasAttached = objc_getAssociatedObject(
            self, &PearsViewControllerAttachedKey);
        if (wasAttached.boolValue) {
            objc_setAssociatedObject(self, &PearsViewControllerAttachedKey,
                                     @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [self beginAppearanceTransition:NO];
            [self endAppearanceTransition];
        }
    }
}
- (void)loadView
{
    if (view != nil)
        return;
    NSString *name = _nibName;
    if (name == nil) {
        name = NSStringFromClass([self class]);
        if ([name hasSuffix:@"Controller"])
            name = [name substringToIndex:name.length - 10];
    }
    NSBundle *bundle = _nibBundle;
    if (bundle == nil) {
        SEL bundleSelector = sel_registerName("bundleForClass:");
        Class bundleClass = [NSBundle class];
        if ([bundleClass respondsToSelector:bundleSelector])
            bundle = ((id (*)(id, SEL, Class))objc_msgSend)(
                bundleClass, bundleSelector, [self class]);
    }
    Class nibClass = NSClassFromString(@"NSNib");
    BOOL attemptedNib = NO;
    if (name.length != 0 && nibClass != Nil) {
        attemptedNib = YES;
        id allocatedNib = ((id (*)(id, SEL))objc_msgSend)(
            nibClass, sel_registerName("alloc"));
        SEL initSelector = sel_registerName("initWithNibNamed:bundle:");
        id nib = [allocatedNib respondsToSelector:initSelector] ?
            ((id (*)(id, SEL, id, id))objc_msgSend)(allocatedNib, initSelector,
                name, bundle) : nil;
        SEL instantiateSelector =
            sel_registerName("instantiateWithOwner:topLevelObjects:");
        if ([nib respondsToSelector:instantiateSelector]) {
            NSArray *objects = nil;
            BOOL loaded = NO;
            @try {
                loaded = ((BOOL (*)(id, SEL, id, id *))objc_msgSend)(
                    nib, instantiateSelector, self, &objects);
            } @catch (NSException *exception) {
                NSLog(@"%@ failed instantiating view nib '%@': %@",
                      NSStringFromClass([self class]), name, exception);
            }
            if (loaded && [objects isKindOfClass:[NSArray class]]) {
                _topLevelObjects = [objects copy];
                if (view != nil)
                    return;
                for (id object in objects) {
                    if ([object isKindOfClass:[NSView class]]) {
                        self.view = object;
                        return;
                    }
                }
            }
        }
    }
    if (name.length != 0 && bundle != nil) {
        SEL bundleLoad = sel_registerName(
            "loadNibNamed:owner:topLevelObjects:");
        if ([bundle respondsToSelector:bundleLoad]) {
            NSArray *objects = nil;
            BOOL loaded = ((BOOL (*)(id, SEL, id, id, id *))objc_msgSend)(
                bundle, bundleLoad, name, self, &objects);
            if (loaded && [objects isKindOfClass:[NSArray class]]) {
                _topLevelObjects = [objects copy];
                if (view != nil)
                    return;
                for (id object in objects) {
                    if ([object isKindOfClass:[NSView class]]) {
                        self.view = object;
                        return;
                    }
                }
            }
        }
    }
    if (name.length != 0 && bundle != [NSBundle mainBundle]) {
        NSBundle *mainBundle = [NSBundle mainBundle];
        SEL bundleLoad = sel_registerName("loadNibNamed:owner:topLevelObjects:");
        if ([mainBundle respondsToSelector:bundleLoad]) {
            NSArray *objects = nil;
            BOOL loaded = ((BOOL (*)(id, SEL, id, id, id *))objc_msgSend)(
                mainBundle, bundleLoad, name, self, &objects);
            if (loaded && [objects isKindOfClass:[NSArray class]]) {
                _topLevelObjects = [objects copy];
                if (view != nil)
                    return;
                for (id object in objects) {
                    if ([object isKindOfClass:[NSView class]]) {
                        self.view = object;
                        return;
                    }
                }
            }
        }
    }
    if (attemptedNib && view == nil)
        NSLog(@"%@ could not load view nib '%@' from bundle %@; using an empty view",
              NSStringFromClass([self class]), name, bundle);
    // Use the property setter so the window attachment/lifecycle bookkeeping
    // is identical for nib-backed and programmatically-created views.
    self.view = [[NSView alloc] initWithFrame:NSZeroRect];
}

- (void)viewDidLoad
{
}

- (void)beginAppearanceTransition:(BOOL)isAppearing
{
    if (isAppearing)
        [self loadViewIfNeeded];
    if ([objc_getAssociatedObject(self,
                                  &PearsViewControllerAppearanceTransitionKey)
            boolValue])
        return;
    BOOL previous = _viewIsAppearing;
    if (previous == (isAppearing != NO))
        return;
    objc_setAssociatedObject(self, &PearsViewControllerAppearanceTransitionKey,
                             @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _viewIsAppearing = isAppearing != NO;
    SEL callback = isAppearing ? @selector(viewWillAppear) : @selector(viewWillDisappear);
    if ([self respondsToSelector:callback]) {
        void (*invoke)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
        invoke(self, callback);
    }
    for (NSViewController *child in self.childViewControllers)
        [child beginAppearanceTransition:isAppearing];
}

- (void)endAppearanceTransition
{
    if (![objc_getAssociatedObject(self,
                                   &PearsViewControllerAppearanceTransitionKey)
             boolValue])
        return;
    objc_setAssociatedObject(self, &PearsViewControllerAppearanceTransitionKey,
                             nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SEL callback = _viewIsAppearing ? @selector(viewDidAppear) :
                                      @selector(viewDidDisappear);
    if ([self respondsToSelector:callback]) {
        void (*invoke)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
        invoke(self, callback);
    }
    for (NSViewController *child in self.childViewControllers)
        [child endAppearanceTransition];
}

- (void)viewWillAppear {}
- (void)viewDidAppear {}
- (void)viewWillDisappear {}
- (void)viewDidDisappear {}

- (void)loadViewIfNeeded
{
    if (view == nil &&
        ![objc_getAssociatedObject(self, &PearsViewControllerLoadingViewKey)
            boolValue]) {
        objc_setAssociatedObject(self, &PearsViewControllerLoadingViewKey,
                                 @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        @try {
            [self loadView];
        } @finally {
            objc_setAssociatedObject(self, &PearsViewControllerLoadingViewKey,
                                     nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        // A subclass may intentionally leave the view unset. In that case the
        // loading callback is deferred until a later successful load.
        if (view != nil &&
            objc_getAssociatedObject(self, &PearsViewControllerDidLoadViewKey) == nil) {
            objc_setAssociatedObject(self, &PearsViewControllerDidLoadViewKey,
                                     self, OBJC_ASSOCIATION_ASSIGN);
            [self viewDidLoad];
        }
    }
}

- (NSView *)viewIfLoaded { return view; }
- (BOOL)isViewLoaded { return view != nil; }

- (NSSize)preferredContentSize
{
    PearsViewControllerSizeBox *storedSize = objc_getAssociatedObject(
        self, &PearsViewControllerPreferredContentSizeKey);
    if (storedSize != nil)
        return storedSize.size;
    return NSZeroSize;
}

- (NSSize)minimumSize
{
    // TODO: derive constraints from the loaded view as AppKit does.
    return NSZeroSize;
}

- (NSSize)maximumSize
{
    // TODO: derive constraints from the loaded view as AppKit does.
    return NSZeroSize;
}

- (void)setPreferredContentSize:(NSSize)size
{
    NSSize oldSize = self.preferredContentSize;
    if (NSEqualSizes(oldSize, size))
        return;

    PearsViewControllerSizeBox *storedSize =
        [[PearsViewControllerSizeBox alloc] init];
    storedSize.size = size;
    objc_setAssociatedObject(self, &PearsViewControllerPreferredContentSizeKey,
                             storedSize, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    NSViewController *parent = self.parentViewController;
    if (parent != nil) {
        [parent childViewControllerDidChangePreferredContentSize:self];
        [parent preferredContentSizeDidChangeForViewController:self];
    }
    NSViewController *presenter = objc_getAssociatedObject(
        self, &PearsViewControllerPresentingControllerKey);
    if (presenter != nil)
        [presenter presentedViewControllerDidChangePreferredContentSize:self];
}

- (void)preferredContentSizeDidChangeForViewController:(NSViewController *)controller
{
    (void)controller;
}

- (void)childViewControllerDidChangePreferredContentSize:(NSViewController *)childController
{
    (void)childController;
}

- (void)presentedViewControllerDidChangePreferredContentSize:(NSViewController *)controller
{
    (void)controller;
}

- (void)presentViewController:(NSViewController *)controller animator:(id)animator
{
    if (controller == nil || controller == self ||
        ![controller isKindOfClass:[NSViewController class]])
        return;

    // A presentation chain is directional just like containment. Reject a
    // controller that is already presenting this controller (or an ancestor
    // presenter), otherwise presenting it would make dismissal traversal
    // ambiguous and create a cycle in the relationship graph.
    for (NSViewController *presenter = self; presenter != nil;
         presenter = presenter.presentingViewController) {
        if (presenter == controller)
            return;
    }

    NSViewController *existingPresenter = objc_getAssociatedObject(
        controller, &PearsViewControllerPresentingControllerKey);
    if (existingPresenter != nil && existingPresenter != self)
        [existingPresenter _removePresentedViewController:controller];
    else if (existingPresenter == self)
        return;

    NSMutableArray *presented = objc_getAssociatedObject(
        self, &PearsViewControllerPresentedControllersKey);
    if (presented == nil) {
        presented = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(self, &PearsViewControllerPresentedControllersKey,
                                 presented, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    @synchronized (self) {
        if ([presented indexOfObjectIdenticalTo:controller] != NSNotFound)
            return;
        [presented addObject:controller];
    }
    objc_setAssociatedObject(controller, &PearsViewControllerPresentingControllerKey,
                             self, OBJC_ASSOCIATION_ASSIGN);
    objc_setAssociatedObject(controller, &PearsViewControllerPresentationAnimatorKey,
                              animator, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [controller loadViewIfNeeded];
    [controller beginAppearanceTransition:YES];
    [self beginAppearanceTransition:NO];
    if ([animator respondsToSelector:@selector(animatePresentationOfViewController:fromViewController:)]) {
        void (*invoke)(id, SEL, id, id) = (void (*)(id, SEL, id, id))objc_msgSend;
        invoke(animator, @selector(animatePresentationOfViewController:fromViewController:),
                controller, self);
    }
    [self endAppearanceTransition];
    [controller endAppearanceTransition];
}

- (NSArray<NSViewController *> *)presentedViewControllers
{
    NSMutableArray *presented = objc_getAssociatedObject(
        self, &PearsViewControllerPresentedControllersKey);
    @synchronized (self) {
        return presented == nil ? @[] : [presented copy];
    }
}

- (NSViewController *)presentingViewController
{
    return objc_getAssociatedObject(self, &PearsViewControllerPresentingControllerKey);
}

- (void)_removePresentedViewController:(NSViewController *)controller
{
    if (controller == nil)
        return;
    NSMutableArray *presented = objc_getAssociatedObject(
        self, &PearsViewControllerPresentedControllersKey);
    if (presented != nil) {
        @synchronized (self) {
            NSUInteger index = [presented indexOfObjectIdenticalTo:controller];
            if (index != NSNotFound)
                [presented removeObjectAtIndex:index];
        }
    }
    if (objc_getAssociatedObject(controller,
                                 &PearsViewControllerPresentingControllerKey) == self)
        objc_setAssociatedObject(controller, &PearsViewControllerPresentingControllerKey,
                                 nil, OBJC_ASSOCIATION_ASSIGN);
    objc_setAssociatedObject(controller, &PearsViewControllerPresentationAnimatorKey,
                             nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)dismissViewController:(NSViewController *)controller
{
    if (controller == nil)
        controller = self;
    NSViewController *presenter = objc_getAssociatedObject(
        controller, &PearsViewControllerPresentingControllerKey);
    if (presenter != nil) {
        [controller beginAppearanceTransition:NO];
        [presenter beginAppearanceTransition:YES];
        id animator = objc_getAssociatedObject(controller,
                                               &PearsViewControllerPresentationAnimatorKey);
        if ([animator respondsToSelector:@selector(animateDismissalOfViewController:fromViewController:)]) {
            void (*invoke)(id, SEL, id, id) = (void (*)(id, SEL, id, id))objc_msgSend;
            invoke(animator, @selector(animateDismissalOfViewController:fromViewController:),
                   controller, presenter);
        }
        [presenter _removePresentedViewController:controller];
        [presenter endAppearanceTransition];
        [controller endAppearanceTransition];
        objc_setAssociatedObject(controller, &PearsViewControllerPresentationAnimatorKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)dismissController:(NSViewController *)controller
{
    [self dismissViewController:controller];
}

- (void)transitionFromViewController:(NSViewController *)fromController
                    toViewController:(NSViewController *)toController
                             options:(NSUInteger)options
                   completionHandler:(void (^)(void))completion
{
    (void)options;
    if (fromController == nil || toController == nil ||
        fromController == toController)
        return;
    if (fromController.parentViewController != self ||
        toController.parentViewController != self)
        return;
    NSView *fromView = fromController.view;
    NSView *toView = toController.view;
    NSView *container = fromView.superview;
    if (container == nil)
        container = toView.superview;
    [toController beginAppearanceTransition:YES];
    [fromController beginAppearanceTransition:NO];
    if (container != nil && toView.superview != container)
        [container addSubview:toView];
    [fromView removeFromSuperview];
    [fromController endAppearanceTransition];
    [toController endAppearanceTransition];
    if (completion != nil)
        completion();
}

- (void)prepareForSegue:(id)segue sender:(id)sender
{
    (void)segue;
    (void)sender;
}

- (BOOL)shouldPerformSegueWithIdentifier:(NSString *)identifier sender:(id)sender
{
    (void)identifier;
    (void)sender;
    return YES;
}

- (void)performSegueWithIdentifier:(NSString *)identifier sender:(id)sender
{
    if (identifier == nil ||
        ![self shouldPerformSegueWithIdentifier:identifier sender:sender])
        return;
    id storyboard = (id)self.storyboard;
    SEL lookup = sel_registerName("segueWithIdentifier:sender:performer:");
    if ([storyboard respondsToSelector:lookup]) {
        id segue = ((id (*)(id, SEL, id, id, id))objc_msgSend)(
            storyboard, lookup, identifier, sender, self);
        if (segue != nil) {
            [self performSegue:segue sender:sender];
            return;
        }
    }
    NSLog(@"%@ has no storyboard segue with identifier '%@'",
          NSStringFromClass([self class]), identifier);
}

- (void)performSegue:(id)segue sender:(id)sender
{
    if (segue == nil)
        return;
    [self prepareForSegue:segue sender:sender];
    SEL performSelector = sel_registerName("perform");
    if ([segue respondsToSelector:performSelector])
        ((void (*)(id, SEL))objc_msgSend)(segue, performSelector);
}

- (NSStoryboard *)storyboard
{
    NSStoryboard *storyboard = objc_getAssociatedObject(
        self, &PearsViewControllerStoryboardKey);
    if (storyboard != nil)
        return storyboard;
    SEL selector = sel_registerName("_storyboard");
    if ([self respondsToSelector:selector]) {
        storyboard = ((id (*)(id, SEL))objc_msgSend)(self, selector);
        if (storyboard != nil)
            objc_setAssociatedObject(self, &PearsViewControllerStoryboardKey,
                storyboard, OBJC_ASSOCIATION_ASSIGN);
    }
    return storyboard;
}

@end
