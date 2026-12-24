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
// that record (an attached sheet also leaves its window for real), and
// isVisible answers from it, so code and tests that read
// visibility state keep working without a window reaching the WindowServer.

#import "HeadlessPresentation.h"

#import <AppKit/AppKit.h>
#import <objc/runtime.h>
#import <stdatomic.h>

static BOOL headlessActive = NO;
static atomic_long absorbedOrders = 0;
static char headlessVisibleKey;
static IMP originalOrderFrontRegardless;

static void TranscriberRecordVisible(NSWindow *window, BOOL visible) {
    objc_setAssociatedObject(window, &headlessVisibleKey, visible ? @YES : nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void TranscriberAbsorbOrderIn(NSWindow *window) {
    atomic_fetch_add(&absorbedOrders, 1);
    TranscriberRecordVisible(window, YES);
}

static BOOL TranscriberClassOwnsMethod(Class cls, SEL selector) {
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
static void TranscriberReplace(SEL selector, id (^makeBlock)(IMP original)) {
    for (Class cls in @[ [NSWindow class], [NSPanel class] ]) {
        if (!TranscriberClassOwnsMethod(cls, selector)) {
            continue;
        }
        Method method = class_getInstanceMethod(cls, selector);
        IMP original = method_getImplementation(method);
        method_setImplementation(method, imp_implementationWithBlock(makeBlock(original)));
    }
}

__attribute__((constructor)) static void TranscriberInstallHeadlessPresentation(void) {
    TranscriberReplace(@selector(orderFront:), ^id(IMP original) {
        return ^(NSWindow *window, id sender) { TranscriberAbsorbOrderIn(window); };
    });
    TranscriberReplace(@selector(orderFrontRegardless), ^id(IMP original) {
        // NSWindow comes first, so this keeps the AppKit implementation.
        if (originalOrderFrontRegardless == NULL) {
            originalOrderFrontRegardless = original;
        }
        return ^(NSWindow *window) { TranscriberAbsorbOrderIn(window); };
    });
    TranscriberReplace(@selector(makeKeyAndOrderFront:), ^id(IMP original) {
        return ^(NSWindow *window, id sender) { TranscriberAbsorbOrderIn(window); };
    });
    TranscriberReplace(@selector(orderBack:), ^id(IMP original) {
        return ^(NSWindow *window, id sender) { TranscriberAbsorbOrderIn(window); };
    });
    TranscriberReplace(@selector(orderWindow:relativeTo:), ^id(IMP original) {
        return ^(NSWindow *window, NSWindowOrderingMode place, NSInteger otherWindow) {
            if (place == NSWindowOut) {
                TranscriberRecordVisible(window, NO);
                if (window.sheetParent != nil) {
                    ((void (*)(id, SEL, NSWindowOrderingMode, NSInteger))original)(
                        window, @selector(orderWindow:relativeTo:), place, otherWindow);
                }
            } else {
                TranscriberAbsorbOrderIn(window);
            }
        };
    });
    TranscriberReplace(@selector(orderOut:), ^id(IMP original) {
        return ^(NSWindow *window, id sender) {
            TranscriberRecordVisible(window, NO);
            // AppKit detaches a sheet from its window only when the sheet is
            // ordered out. Absorbed, an ended sheet stayed attached for good.
            if (window.sheetParent != nil) {
                ((void (*)(id, SEL, id))original)(window, @selector(orderOut:), sender);
            }
        };
    });
    TranscriberReplace(@selector(setIsVisible:), ^id(IMP original) {
        return ^(NSWindow *window, BOOL visible) {
            if (visible) {
                TranscriberAbsorbOrderIn(window);
            } else {
                TranscriberRecordVisible(window, NO);
            }
        };
    });
    TranscriberReplace(@selector(isVisible), ^id(IMP original) {
        return ^BOOL(NSWindow *window) {
            return objc_getAssociatedObject(window, &headlessVisibleKey) != nil;
        };
    });
    // The close method keeps its own work (delegate callbacks, release when closed). The
    // record clears first, because a window released when closed may be gone
    // once the original returns.
    TranscriberReplace(@selector(close), ^id(IMP original) {
        return ^(NSWindow *window) {
            TranscriberRecordVisible(window, NO);
            ((void (*)(id, SEL))original)(window, @selector(close));
        };
    });
    headlessActive = YES;
}

void TranscriberHeadlessPresentationOrderInTransparent(NSWindow *window) {
    // AppKit traps window-server changes made off the main thread, and async
    // tests often call in from the cooperative pool.
    if (![NSThread isMainThread]) {
        dispatch_sync(dispatch_get_main_queue(), ^{ TranscriberHeadlessPresentationOrderInTransparent(window); });
        return;
    }
    window.alphaValue = 0;
    window.ignoresMouseEvents = YES;
    ((void (*)(id, SEL))originalOrderFrontRegardless)(window, @selector(orderFrontRegardless));
    TranscriberRecordVisible(window, YES);
}

BOOL TranscriberHeadlessPresentationIsActive(void) {
    return headlessActive;
}

NSInteger TranscriberHeadlessPresentationAbsorbedOrderCount(void) {
    return (NSInteger)atomic_load(&absorbedOrders);
}
