#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <rootless.h>

#define kPrefsPath ROOT_PATH_NS(@"/var/mobile/Library/Preferences/com.custom.auroraglass.plist")
#define kPrefsChangedNotification "com.custom.auroraglass/prefsChanged"

static char kAuroraRimLayerKey;
static char kAuroraRimMaskKey;
static char kAuroraSheenLayerKey;
static char kAuroraWashLayerKey;

// Preferences state
static BOOL gEnabled = YES;
static BOOL gDockEnabled = YES;
static BOOL gNotifEnabled = YES;
static BOOL gCCEnabled = YES;
static NSString *gPreset = @"aurora";
static CGFloat gBorderAlpha = 0.65;
static CGFloat gTintAlpha = 0.16;
static CGFloat gDockRadius = 28.0;

// Minimal lightweight declarations for SpringBoard / UIKit private views (iOS 15+)
@interface SBDockView : UIView
@end

@interface NCNotificationShortLookView : UIView
@end

@interface CCUIContentModuleContainerViewController : UIViewController
@end

static void AGLoadPreferences(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
    if (!prefs) {
        prefs = [NSDictionary dictionaryWithContentsOfFile:@"/var/mobile/Library/Preferences/com.custom.auroraglass.plist"];
    }
    if (!prefs) return;

    if (prefs[@"enabled"]) gEnabled = [prefs[@"enabled"] boolValue];
    if (prefs[@"dockEnabled"]) gDockEnabled = [prefs[@"dockEnabled"] boolValue];
    if (prefs[@"notifEnabled"]) gNotifEnabled = [prefs[@"notifEnabled"] boolValue];
    if (prefs[@"ccEnabled"]) gCCEnabled = [prefs[@"ccEnabled"] boolValue];
    if ([prefs[@"preset"] isKindOfClass:[NSString class]]) gPreset = prefs[@"preset"];
    if (prefs[@"borderAlpha"]) gBorderAlpha = [prefs[@"borderAlpha"] doubleValue];
    if (prefs[@"tintAlpha"]) gTintAlpha = [prefs[@"tintAlpha"] doubleValue];
    if (prefs[@"dockRadius"]) gDockRadius = [prefs[@"dockRadius"] doubleValue];
}

static NSArray *AGPresetColors(CGFloat alpha) {
    if ([gPreset isEqualToString:@"ocean"]) {
        return @[
            (__bridge id)[UIColor colorWithRed:0.22 green:0.74 blue:0.97 alpha:alpha].CGColor,
            (__bridge id)[UIColor colorWithRed:0.18 green:0.83 blue:0.75 alpha:alpha].CGColor,
            (__bridge id)[UIColor colorWithRed:0.38 green:0.65 blue:0.98 alpha:alpha].CGColor
        ];
    }
    if ([gPreset isEqualToString:@"solar"]) {
        return @[
            (__bridge id)[UIColor colorWithRed:0.98 green:0.57 blue:0.24 alpha:alpha].CGColor,
            (__bridge id)[UIColor colorWithRed:0.93 green:0.28 blue:0.60 alpha:alpha].CGColor,
            (__bridge id)[UIColor colorWithRed:0.66 green:0.33 blue:0.97 alpha:alpha].CGColor
        ];
    }
    if ([gPreset isEqualToString:@"mint"]) {
        return @[
            (__bridge id)[UIColor colorWithRed:0.20 green:0.83 blue:0.60 alpha:alpha].CGColor,
            (__bridge id)[UIColor colorWithRed:0.13 green:0.83 blue:0.93 alpha:alpha].CGColor,
            (__bridge id)[UIColor colorWithRed:0.51 green:0.55 blue:0.97 alpha:alpha].CGColor
        ];
    }
    // Default: Aurora Prism
    return @[
        (__bridge id)[UIColor colorWithRed:0.13 green:0.83 blue:0.93 alpha:alpha].CGColor,
        (__bridge id)[UIColor colorWithRed:0.66 green:0.33 blue:0.97 alpha:alpha].CGColor,
        (__bridge id)[UIColor colorWithRed:0.93 green:0.28 blue:0.60 alpha:alpha].CGColor
    ];
}

static void AGRemoveGlassFromView(UIView *view) {
    if (!view) return;
    CAGradientLayer *rim = objc_getAssociatedObject(view, &kAuroraRimLayerKey);
    CAGradientLayer *sheen = objc_getAssociatedObject(view, &kAuroraSheenLayerKey);
    CAGradientLayer *wash = objc_getAssociatedObject(view, &kAuroraWashLayerKey);
    if (rim) [rim removeFromSuperlayer];
    if (sheen) [sheen removeFromSuperlayer];
    if (wash) [wash removeFromSuperlayer];
    objc_setAssociatedObject(view, &kAuroraRimLayerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(view, &kAuroraRimMaskKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(view, &kAuroraSheenLayerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(view, &kAuroraWashLayerKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void AGApplyGlassToView(UIView *view, CGFloat cornerRadius, CGFloat rimWidth, BOOL continuous) {
    if (!view) return;
    CGRect bounds = view.bounds;
    if (bounds.size.width < 12.0 || bounds.size.height < 12.0) return;

    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    view.layer.cornerRadius = cornerRadius;
        if (continuous) {
        if (@available(iOS 13.0, *)) {
            view.layer.cornerCurve = kCACornerCurveContinuous;
        }
    }

    // 1. Colored aurora translucent wash layer (behind content)
    CAGradientLayer *wash = objc_getAssociatedObject(view, &kAuroraWashLayerKey);
    if (!wash) {
        wash = [CAGradientLayer layer];
        wash.startPoint = CGPointMake(0.0, 0.0);
        wash.endPoint = CGPointMake(1.0, 1.0);
        wash.name = @"AuroraGlassWash";
        [view.layer insertSublayer:wash atIndex:0];
        objc_setAssociatedObject(view, &kAuroraWashLayerKey, wash, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    wash.frame = bounds;
    wash.cornerRadius = cornerRadius;
    wash.colors = AGPresetColors(gTintAlpha);

    // 2. Top curved specular glass sheen
    CAGradientLayer *sheen = objc_getAssociatedObject(view, &kAuroraSheenLayerKey);
    if (!sheen) {
        sheen = [CAGradientLayer layer];
        sheen.startPoint = CGPointMake(0.5, 0.0);
        sheen.endPoint = CGPointMake(0.5, 0.65);
        sheen.name = @"AuroraGlassSheen";
        [view.layer insertSublayer:sheen above:wash];
        objc_setAssociatedObject(view, &kAuroraSheenLayerKey, sheen, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    sheen.frame = CGRectMake(0, 0, bounds.size.width, bounds.size.height * 0.56);
    sheen.cornerRadius = cornerRadius;
    sheen.colors = @[
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.24].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.05].CGColor,
        (__bridge id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
    ];

    // 3. Prismatic iridescent border rim (masked gradient stroke)
    CAGradientLayer *rim = objc_getAssociatedObject(view, &kAuroraRimLayerKey);
    CAShapeLayer *mask = objc_getAssociatedObject(view, &kAuroraRimMaskKey);
    if (!rim || !mask) {
        rim = [CAGradientLayer layer];
        rim.startPoint = CGPointMake(0.0, 0.0);
        rim.endPoint = CGPointMake(1.0, 1.0);
        rim.name = @"AuroraGlassRim";

        mask = [CAShapeLayer layer];
        mask.fillColor = [UIColor clearColor].CGColor;
        mask.strokeColor = [UIColor whiteColor].CGColor;
        rim.mask = mask;

        [view.layer addSublayer:rim];
        objc_setAssociatedObject(view, &kAuroraRimLayerKey, rim, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(view, &kAuroraRimMaskKey, mask, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    rim.frame = bounds;
    rim.colors = AGPresetColors(gBorderAlpha);
    mask.frame = bounds;
    mask.lineWidth = rimWidth;
    CGRect inset = CGRectInset(bounds, rimWidth * 0.5, rimWidth * 0.5);
    mask.path = [UIBezierPath bezierPathWithRoundedRect:inset cornerRadius:MAX(0.0, cornerRadius - rimWidth * 0.5)].CGPath;

    [CATransaction commit];
}

// ---------- SpringBoard Hooks ----------

%hook SBDockView

- (void)layoutSubviews {
    %orig;
    if (!gEnabled || !gDockEnabled) {
        AGRemoveGlassFromView(self);
        return;
    }

    // Style dock background view if present, otherwise style dock container safely
    UIView *target = self;
    for (UIView *sub in self.subviews) {
        NSString *cls = NSStringFromClass([sub class]);
        if ([cls containsString:@"Background"] || [cls containsString:@"WallpaperEffect"] || [cls containsString:@"Material"]) {
            if (sub.bounds.size.width > self.bounds.size.width * 0.6) {
                target = sub;
                break;
            }
        }
    }
    AGApplyGlassToView(target, gDockRadius, 1.4, YES);
}

%end

%hook NCNotificationShortLookView

- (void)layoutSubviews {
    %orig;
    if (!gEnabled || !gNotifEnabled) {
        AGRemoveGlassFromView(self);
        return;
    }
    AGApplyGlassToView(self, 20.0, 1.25, YES);
}

%end

%hook CCUIContentModuleContainerViewController

- (void)viewDidLayoutSubviews {
    %orig;
    UIView *target = self.view;
    if (!target) return;
    if (!gEnabled || !gCCEnabled) {
        AGRemoveGlassFromView(target);
        return;
    }
    CGFloat radius = MIN(22.0, MIN(target.bounds.size.width, target.bounds.size.height) * 0.28);
    AGApplyGlassToView(target, radius, 1.2, YES);
}

%end

static void AGPrefsChangedCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    AGLoadPreferences();
}

%ctor {
    AGLoadPreferences();
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        AGPrefsChangedCallback,
        CFSTR(kPrefsChangedNotification),
        NULL,
        CFNotificationSuspensionBehaviorDeliverImmediately
    );
}
