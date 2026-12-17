// ───────────────────────────────────────────────────────────────
// MODULE: Headless Presentation Test Support
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class NSWindow;

/// True once the load-time guard has taken over NSWindow ordering in this test process.
FOUNDATION_EXPORT BOOL MuesliHeadlessPresentationIsActive(void);

/// How many requests to bring a window on screen the guard has absorbed since load.
FOUNDATION_EXPORT NSInteger MuesliHeadlessPresentationAbsorbedOrderCount(void);

/// Orders a window in for real, fully transparent and passing pointer events through,
/// for the rare test whose view only updates in a window the WindowServer holds.
/// The window also counts as visible.
FOUNDATION_EXPORT void MuesliHeadlessPresentationOrderInTransparent(NSWindow *window);

NS_ASSUME_NONNULL_END
