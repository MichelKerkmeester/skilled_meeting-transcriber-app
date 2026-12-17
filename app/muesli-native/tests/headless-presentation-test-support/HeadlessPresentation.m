// ───────────────────────────────────────────────────────────────
// MODULE: Headless Presentation Test Support
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Tests build real controllers, and those controllers order real panels and
// windows in: notifications, indicator pills, permission guides, the app
// windows. The test gate runs many times a day on a machine someone is using,
// so every one of those orders used to land on the real screen.
//
// This target is linked into the test bundle only. A load-time constructor
// replaces NSWindow's ordering methods before any test runs, so no test can
// forget to opt in and the running app never sees the change. Ordering in
// becomes a no-op that records the window as visible, ordering out clears
// that record, and isVisible answers from it, so code and tests that read
// visibility state keep working without a window reaching the WindowServer.

#import "HeadlessPresentation.h"

#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#import <stdatomic.h>

static BOOL headlessActive = NO;
static atomic_long absorbedOrders = 0;
static char headlessVisibleKey;
static IMP originalOrderFrontRegardless;

static void MuesliRecordVisible(NSWindow *window, BOOL visible) {
    objc_setAssociatedObject(window, &headlessVisibleKey, visible ? @YES : nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void MuesliAbsorbOrderIn(NSWindow *window) {
    atomic_fetch_add(&absorbedOrders, 1);
    MuesliRecordVisible(window, YES);
}

static BOOL MuesliClassOwnsMethod(Class cls, SEL selector) {
    unsigned int count = 0;
    Method *methods = class_copyMethodList(cls, &count);
    BOOL owns = NO;
    for (unsigned int index = 0; index < count && !owns; index++) {
        owns = method_getName(methods[index]) == selector;
    }
    free(methods);
    return owns;
}

// NSPanel may carry its own copy of an ordering method, so each class that
// owns the selector gets the replacement, not only NSWindow.
static void MuesliReplace(SEL selector, id (^makeBlock)(IMP original)) {
    for (Class cls in @[ [NSWindow class], [NSPanel class] ]) {
        if (!MuesliClassOwnsMethod(cls, selector)) {
            continue;
        }
        Method method = class_getInstanceMethod(cls, selector);
        IMP original = method_getImplementation(method);
        method_setImplementation(method, imp_implementationWithBlock(makeBlock(original)));
    }
}

__attribute__((constructor)) static void MuesliInstallHeadlessPresentation(void) {
    MuesliReplace(@selector(orderFront:), ^id(IMP original) {
        return ^(NSWindow *window, id sender) { MuesliAbsorbOrderIn(window); };
    });
    MuesliReplace(@selector(orderFrontRegardless), ^id(IMP original) {
        // NSWindow comes first, so this keeps the AppKit implementation.
        if (originalOrderFrontRegardless == NULL) {
            originalOrderFrontRegardless = original;
        }
        return ^(NSWindow *window) { MuesliAbsorbOrderIn(window); };
    });
    MuesliReplace(@selector(makeKeyAndOrderFront:), ^id(IMP original) {
        return ^(NSWindow *window, id sender) { MuesliAbsorbOrderIn(window); };
    });
    MuesliReplace(@selector(orderBack:), ^id(IMP original) {
        return ^(NSWindow *window, id sender) { MuesliAbsorbOrderIn(window); };
    });
    MuesliReplace(@selector(orderWindow:relativeTo:), ^id(IMP original) {
        return ^(NSWindow *window, NSWindowOrderingMode place, NSInteger otherWindow) {
            if (place == NSWindowOut) {
                MuesliRecordVisible(window, NO);
            } else {
                MuesliAbsorbOrderIn(window);
            }
        };
    });
    MuesliReplace(@selector(orderOut:), ^id(IMP original) {
        return ^(NSWindow *window, id sender) { MuesliRecordVisible(window, NO); };
    });
    MuesliReplace(@selector(setIsVisible:), ^id(IMP original) {
        return ^(NSWindow *window, BOOL visible) {
            if (visible) {
                MuesliAbsorbOrderIn(window);
            } else {
                MuesliRecordVisible(window, NO);
            }
        };
    });
    MuesliReplace(@selector(isVisible), ^id(IMP original) {
        return ^BOOL(NSWindow *window) {
            return objc_getAssociatedObject(window, &headlessVisibleKey) != nil;
        };
    });
    // The close method keeps its own work (delegate callbacks, release when closed). The
    // record clears first, because a window released when closed may be gone
    // once the original returns.
    MuesliReplace(@selector(close), ^id(IMP original) {
        return ^(NSWindow *window) {
            MuesliRecordVisible(window, NO);
            ((void (*)(id, SEL))original)(window, @selector(close));
        };
    });
    headlessActive = YES;
}

void MuesliHeadlessPresentationOrderInTransparent(NSWindow *window) {
    // AppKit traps window-server changes made off the main thread, and async
    // tests often call in from the cooperative pool.
    if (![NSThread isMainThread]) {
        dispatch_sync(dispatch_get_main_queue(), ^{ MuesliHeadlessPresentationOrderInTransparent(window); });
        return;
    }
    window.alphaValue = 0;
    window.ignoresMouseEvents = YES;
    ((void (*)(id, SEL))originalOrderFrontRegardless)(window, @selector(orderFrontRegardless));
    MuesliRecordVisible(window, YES);
}

BOOL MuesliHeadlessPresentationIsActive(void) {
    return headlessActive;
}

NSInteger MuesliHeadlessPresentationAbsorbedOrderCount(void) {
    return (NSInteger)atomic_load(&absorbedOrders);
}
