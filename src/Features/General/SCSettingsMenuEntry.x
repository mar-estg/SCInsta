#import <objc/runtime.h>
#import "../../InstagramHeaders.h"
#import "../../Settings/SCISettingsViewController.h"

static char kSCIMoreLongPressKey;
static char kSCIWindowTapGestureKey;

// Show SCInsta tweak settings by holding on the settings/more icon under profile for ~1 second
%hook IGBadgedNavigationButton
- (void)didMoveToWindow {
    %orig;

    if ([self.accessibilityIdentifier isEqualToString:@"profile-more-button"]) {
        [self addLongPressGestureRecognizer];
    }

    return;
}

%new - (void)addLongPressGestureRecognizer {
    if (!objc_getAssociatedObject(self, &kSCIMoreLongPressKey)) {
        NSLog(@"[SCInsta] Adding tweak settings long press gesture recognizer");

        UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        [self addGestureRecognizer:longPress];
        objc_setAssociatedObject(self, &kSCIMoreLongPressKey, longPress, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
%new - (void)handleLongPress:(UILongPressGestureRecognizer *)sender {
    if (sender.state != UIGestureRecognizerStateBegan) return;
    
    NSLog(@"[SCInsta] Tweak settings gesture activated");

    [SCIUtils showSettingsVC:[self window]];
}
%end

// Quick access to tweak settings by holding on home tab button
%hook IGTabBarButton
- (void)didMoveToSuperview {
    %orig;

    // Only work on home/feed tab
    if (![self.accessibilityIdentifier isEqualToString:@"mainfeed-tab"]) return;
    
    if ([SCIUtils getBoolPref:@"settings_shortcut"]) {
        UILongPressGestureRecognizer *longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        longPress.minimumPressDuration = 0.3;
        
        // Take precidence over existing gesture recognizers
        for (UIGestureRecognizer *existing in self.gestureRecognizers) {
            [existing requireGestureRecognizerToFail:longPress];
        }
        
        [self addGestureRecognizer:longPress];
    }
}
%new - (void)handleLongPress:(UILongPressGestureRecognizer *)sender {
    if (sender.state != UIGestureRecognizerStateBegan) return;

    [SCIUtils showSettingsVC:[self window]];
}
%end

// Reliable fallback: 3-finger double-tap anywhere opens SCInsta settings (works on all IG versions)
%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;

    if (!objc_getAssociatedObject(self, &kSCIWindowTapGestureKey)) {
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(sci_handleThreeFingerDoubleTap:)];
        tap.numberOfTouchesRequired = 3;
        tap.numberOfTapsRequired = 2;
        tap.cancelsTouchesInView = NO;
        [self addGestureRecognizer:tap];
        objc_setAssociatedObject(self, &kSCIWindowTapGestureKey, tap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
%new - (void)sci_handleThreeFingerDoubleTap:(UITapGestureRecognizer *)sender {
    if (sender.state == UIGestureRecognizerStateEnded) {
        [SCIUtils showSettingsVC:self];
    }
}
%end
