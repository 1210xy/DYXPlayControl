// Tweak.xm
// DYXPlayControl v5.2 - 双指长按呼出(隐藏X球) + 事件触发黑屏保护 + 配置导出/恢复

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <math.h>

static NSString * const kDYXConfigChanged = @"kDYXConfigChanged";
static NSString * const kDYXExportFileName = @"DYXPlayControl_config.json";

typedef NS_ENUM(NSInteger, DYXElementType) {
    DYXElAvatar = 0,
    DYXElNickname,
    DYXElDesc,
    DYXElInteractionStack,
    DYXElLikeBtn,
    DYXElCommentBtn,
    DYXElFavoriteBtn,
    DYXElShareBtn,
    DYXElTopBar,
    DYXElBottomHome,
    DYXElBottomFriends,
    DYXElBottomPlus,
    DYXElBottomMessages,
    DYXElBottomMe,
    DYXElMusicInfo,
    DYXElProgressBar,
    DYXElGlobalIcons,
    DYXElFreeTarget,
    DYXElCount
};

@protocol DYXFloatPanelRefreshable <NSObject>
- (void)refreshChannelButtons;
- (void)updatePickLabel;
@end

static void DYXUpdateTwoFingerGesture(void);
static void DYXUpdatePickGesture(void);
static void DYXApplyFullscreenToHierarchy(UIView *root);
static BOOL DYXContainsVideoView(UIView *v);
static void DYXEmergencyRestoreAll(void);
static void DYXScheduleRiskCheck(NSTimeInterval delay);

#pragma mark - Store

@interface DYXStore : NSObject
+ (instancetype)shared;

- (BOOL)enabled;
- (void)setEnabled:(BOOL)v;
- (BOOL)cleanMode;
- (void)setCleanMode:(BOOL)v;
- (BOOL)hideTopBar;
- (void)setHideTopBar:(BOOL)v;
- (BOOL)hideBottomBar;
- (void)setHideBottomBar:(BOOL)v;
- (BOOL)hideDescMusic;
- (void)setHideDescMusic:(BOOL)v;
- (BOOL)hidePaitongkuan;
- (void)setHidePaitongkuan:(BOOL)v;
- (BOOL)hideRelatedSearch;
- (void)setHideRelatedSearch:(BOOL)v;
- (BOOL)fullscreenPlay;
- (void)setFullscreenPlay:(BOOL)v;
- (BOOL)twoFingerGesture;
- (void)setTwoFingerGesture:(BOOL)v;
- (BOOL)pickMode;
- (void)setPickMode:(BOOL)v;

- (CGFloat)left:(DYXElementType)t;
- (CGFloat)right:(DYXElementType)t;
- (CGFloat)up:(DYXElementType)t;
- (CGFloat)down:(DYXElementType)t;
- (CGFloat)scale:(DYXElementType)t;
- (CGFloat)alpha:(DYXElementType)t;

- (void)setLeft:(CGFloat)v type:(DYXElementType)t;
- (void)setRight:(CGFloat)v type:(DYXElementType)t;
- (void)setUp:(CGFloat)v type:(DYXElementType)t;
- (void)setDown:(CGFloat)v type:(DYXElementType)t;
- (void)setScale:(CGFloat)v type:(DYXElementType)t;
- (void)setAlpha:(CGFloat)v type:(DYXElementType)t;

- (BOOL)typeHasCustom:(DYXElementType)t;
- (void)resetType:(DYXElementType)t;
- (void)resetAll;
- (NSDictionary *)exportDict;
- (BOOL)importDict:(NSDictionary *)dict;

- (BOOL)topChannelHidden:(NSInteger)idx;
- (void)setTopChannelHidden:(BOOL)hidden index:(NSInteger)idx;
@end

@implementation DYXStore

+ (instancetype)shared {
    static DYXStore *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [DYXStore new]; });
    return s;
}

- (NSUserDefaults *)ud { return [NSUserDefaults standardUserDefaults]; }
- (NSString *)prefix:(DYXElementType)t { return [NSString stringWithFormat:@"dyx3_e_%ld_", (long)t]; }

- (void)notify {
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:kDYXConfigChanged object:nil];
}

- (BOOL)enabled {
    id v = [[self ud] objectForKey:@"dyx3_enable"];
    return v ? [v boolValue] : YES;
}
- (void)setEnabled:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_enable"]; [self notify]; }

- (BOOL)cleanMode { return [[self ud] boolForKey:@"dyx3_clean"]; }
- (void)setCleanMode:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_clean"]; [self notify]; }

- (BOOL)hideTopBar { return [[self ud] boolForKey:@"dyx3_hide_top"]; }
- (void)setHideTopBar:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_hide_top"]; [self notify]; }

- (BOOL)hideBottomBar { return [[self ud] boolForKey:@"dyx3_hide_bottom"]; }
- (void)setHideBottomBar:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_hide_bottom"]; [self notify]; }

- (BOOL)hideDescMusic { return [[self ud] boolForKey:@"dyx3_hide_desc"]; }
- (void)setHideDescMusic:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_hide_desc"]; [self notify]; }

- (BOOL)hidePaitongkuan { return [[self ud] boolForKey:@"dyx3_hide_ptk"]; }
- (void)setHidePaitongkuan:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_hide_ptk"]; [self notify]; }

- (BOOL)hideRelatedSearch { return [[self ud] boolForKey:@"dyx3_hide_rs"]; }
- (void)setHideRelatedSearch:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_hide_rs"]; [self notify]; }

- (BOOL)fullscreenPlay { return [[self ud] boolForKey:@"dyx3_fullscreen"]; }
- (void)setFullscreenPlay:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_fullscreen"]; [self notify]; }

- (BOOL)twoFingerGesture {
    id v = [[self ud] objectForKey:@"dyx3_twofinger"];
    return v ? [v boolValue] : YES;
}
- (void)setTwoFingerGesture:(BOOL)v { [[self ud] setBool:v forKey:@"dyx3_twofinger"]; [self notify]; }

- (BOOL)pickMode { return [[self ud] boolForKey:@"dyx4_pick"]; }
- (void)setPickMode:(BOOL)v { [[self ud] setBool:v forKey:@"dyx4_pick"]; [self notify]; }

- (CGFloat)numForKey:(NSString *)k def:(CGFloat)d {
    id v = [[self ud] objectForKey:k];
    return v ? [v doubleValue] : d;
}
- (void)setNum:(CGFloat)v key:(NSString *)k {
    [[self ud] setDouble:v forKey:k];
    [self notify];
}

- (CGFloat)left:(DYXElementType)t { return [self numForKey:[[self prefix:t] stringByAppendingString:@"l"] def:0]; }
- (CGFloat)right:(DYXElementType)t { return [self numForKey:[[self prefix:t] stringByAppendingString:@"r"] def:0]; }
- (CGFloat)up:(DYXElementType)t { return [self numForKey:[[self prefix:t] stringByAppendingString:@"u"] def:0]; }
- (CGFloat)down:(DYXElementType)t { return [self numForKey:[[self prefix:t] stringByAppendingString:@"d"] def:0]; }
- (CGFloat)scale:(DYXElementType)t { return [self numForKey:[[self prefix:t] stringByAppendingString:@"s"] def:1.0]; }
- (CGFloat)alpha:(DYXElementType)t { return [self numForKey:[[self prefix:t] stringByAppendingString:@"a"] def:1.0]; }

- (void)setLeft:(CGFloat)v type:(DYXElementType)t { [self setNum:v key:[[self prefix:t] stringByAppendingString:@"l"]]; }
- (void)setRight:(CGFloat)v type:(DYXElementType)t { [self setNum:v key:[[self prefix:t] stringByAppendingString:@"r"]]; }
- (void)setUp:(CGFloat)v type:(DYXElementType)t { [self setNum:v key:[[self prefix:t] stringByAppendingString:@"u"]]; }
- (void)setDown:(CGFloat)v type:(DYXElementType)t { [self setNum:v key:[[self prefix:t] stringByAppendingString:@"d"]]; }
- (void)setScale:(CGFloat)v type:(DYXElementType)t { [self setNum:v key:[[self prefix:t] stringByAppendingString:@"s"]]; }
- (void)setAlpha:(CGFloat)v type:(DYXElementType)t { [self setNum:v key:[[self prefix:t] stringByAppendingString:@"a"]]; }

- (BOOL)typeHasCustom:(DYXElementType)t {
    return fabs([self left:t]) > 0.001 || fabs([self right:t]) > 0.001 ||
           fabs([self up:t]) > 0.001 || fabs([self down:t]) > 0.001 ||
           fabs([self scale:t] - 1.0) > 0.001 || fabs([self alpha:t] - 1.0) > 0.001;
}

- (void)resetType:(DYXElementType)t {
    NSUserDefaults *ud = [self ud];
    NSString *p = [self prefix:t];
    [ud removeObjectForKey:[p stringByAppendingString:@"l"]];
    [ud removeObjectForKey:[p stringByAppendingString:@"r"]];
    [ud removeObjectForKey:[p stringByAppendingString:@"u"]];
    [ud removeObjectForKey:[p stringByAppendingString:@"d"]];
    [ud removeObjectForKey:[p stringByAppendingString:@"s"]];
    [ud removeObjectForKey:[p stringByAppendingString:@"a"]];
    [self notify];
}

- (void)resetAll {
    NSUserDefaults *ud = [self ud];
    [ud removeObjectForKey:@"dyx3_enable"];
    [ud removeObjectForKey:@"dyx3_clean"];
    [ud removeObjectForKey:@"dyx3_hide_top"];
    [ud removeObjectForKey:@"dyx3_hide_bottom"];
    [ud removeObjectForKey:@"dyx3_hide_desc"];
    [ud removeObjectForKey:@"dyx3_hide_ptk"];
    [ud removeObjectForKey:@"dyx3_hide_rs"];
    [ud removeObjectForKey:@"dyx3_fullscreen"];
    [ud removeObjectForKey:@"dyx4_pick"];
    for (NSInteger i = 0; i < (NSInteger)DYXElCount; i++) {
        NSString *p = [self prefix:(DYXElementType)i];
        [ud removeObjectForKey:[p stringByAppendingString:@"l"]];
        [ud removeObjectForKey:[p stringByAppendingString:@"r"]];
        [ud removeObjectForKey:[p stringByAppendingString:@"u"]];
        [ud removeObjectForKey:[p stringByAppendingString:@"d"]];
        [ud removeObjectForKey:[p stringByAppendingString:@"s"]];
        [ud removeObjectForKey:[p stringByAppendingString:@"a"]];
    }
    for (NSInteger i = 0; i < 30; i++) {
        [ud removeObjectForKey:[NSString stringWithFormat:@"dyx3_top_ch_%ld", (long)i]];
    }
    [self notify];
}

- (NSDictionary *)exportDict {
    NSMutableDictionary *d = [NSMutableDictionary dictionary];
    for (NSString *key in [[self ud] dictionaryRepresentation].allKeys) {
        if ([key hasPrefix:@"dyx3_"] || [key hasPrefix:@"dyx4_"]) {
            id val = [[self ud] objectForKey:key];
            if (val) d[key] = val;
        }
    }
    return d.copy;
}

- (BOOL)importDict:(NSDictionary *)dict {
    if (![dict isKindOfClass:[NSDictionary class]]) return NO;
    NSUserDefaults *ud = [self ud];
    for (NSString *key in [ud dictionaryRepresentation].allKeys) {
        if ([key hasPrefix:@"dyx3_"] || [key hasPrefix:@"dyx4_"]) {
            [ud removeObjectForKey:key];
        }
    }
    for (id key in dict) {
        if (![key isKindOfClass:[NSString class]]) continue;
        NSString *k = (NSString *)key;
        if ([k hasPrefix:@"dyx3_"] || [k hasPrefix:@"dyx4_"]) {
            [ud setObject:dict[key] forKey:k];
        }
    }
    [self notify];
    return YES;
}

- (BOOL)topChannelHidden:(NSInteger)idx {
    return [[self ud] boolForKey:[NSString stringWithFormat:@"dyx3_top_ch_%ld", (long)idx]];
}
- (void)setTopChannelHidden:(BOOL)hidden index:(NSInteger)idx {
    [[self ud] setBool:hidden forKey:[NSString stringWithFormat:@"dyx3_top_ch_%ld", (long)idx]];
    [self notify];
}
@end

#pragma mark - Globals & Helpers

static UIWindow *DYXKeyWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) {
            if (w.isKeyWindow) return w;
        }
    }
    return UIApplication.sharedApplication.windows.firstObject;
}

static const void *kDYXOrigAlphaKey = &kDYXOrigAlphaKey;
static const void *kDYXOrigTransformKey = &kDYXOrigTransformKey;
static const void *kDYXOrigHiddenKey = &kDYXOrigHiddenKey;
static const void *kDYXOurHiddenKey = &kDYXOurHiddenKey;
static const void *kDYXOrigFrameKey = &kDYXOrigFrameKey;
static const void *kDYXPickTapKey = &kDYXPickTapKey;

static __weak UIView *gDYXFreeTarget = nil;
static NSMutableArray<NSString *> *gDYXTopChannelTitles = nil;
static __weak id gDYXPanelRef = nil;
static BOOL gDYXEmergencyRestoring = NO;
static BOOL gDYXHasAppliedModifications = NO;

static BOOL DYXIsProtectedVideoContainer(UIView *v) {
    if (!v) return NO;
    if ([v isKindOfClass:[UIWindow class]]) return YES;
    NSString *cls = NSStringFromClass(v.class);
    if ([cls isEqualToString:@"AWEFeedViewCell"] ||
        [cls isEqualToString:@"AWEFeedTableView"] ||
        [cls isEqualToString:@"TTPlayerView"] ||
        [cls isEqualToString:@"TTMetalViewVP"]) {
        return YES;
    }
    return NO;
}

static BOOL DYXContainsVideoView(UIView *v) {
    if (!v) return NO;
    if (v.subviews.count == 0) return NO;
    NSString *cls = NSStringFromClass(v.class);
    if ([cls isEqualToString:@"TTPlayerView"] ||
        [cls isEqualToString:@"TTMetalViewVP"] ||
        [cls isEqualToString:@"AWEAwemePlayVideoPauseIcon"] ||
        [cls isEqualToString:@"AWEFeedViewCell"]) {
        return YES;
    }
    NSMutableArray *stack = [NSMutableArray arrayWithObject:v];
    NSInteger visited = 0;
    while (stack.count > 0 && visited < 150) {
        UIView *cur = stack.lastObject;
        [stack removeLastObject];
        visited++;
        NSString *c = NSStringFromClass(cur.class);
        if ([c isEqualToString:@"TTPlayerView"] ||
            [c isEqualToString:@"TTMetalViewVP"] ||
            [c isEqualToString:@"AWEAwemePlayVideoPauseIcon"]) {
            return YES;
        }
        for (UIView *sub in cur.subviews) [stack addObject:sub];
    }
    return NO;
}

static void DYXSetForcedHidden(UIView *v, BOOL hide) {
    if (!v || DYXIsProtectedVideoContainer(v)) return;
    if (hide && DYXContainsVideoView(v)) return;

    UIWindow *win = DYXKeyWindow();
    if (hide && win) {
        CGFloat w = v.bounds.size.width;
        CGFloat h = v.bounds.size.height;
        if (w >= win.bounds.size.width * 0.75 && h >= win.bounds.size.height * 0.35) {
            return;
        }
    }

    BOOL ours = [objc_getAssociatedObject(v, kDYXOurHiddenKey) boolValue];
    if (hide) {
        if (!ours) {
            objc_setAssociatedObject(v, kDYXOrigHiddenKey, @(v.hidden), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(v, kDYXOurHiddenKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            gDYXHasAppliedModifications = YES;
        }
        v.hidden = YES;
    } else {
        if (ours) {
            NSNumber *orig = objc_getAssociatedObject(v, kDYXOrigHiddenKey);
            v.hidden = orig ? orig.boolValue : NO;
            objc_setAssociatedObject(v, kDYXOurHiddenKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
}

static void DYXRestoreView(UIView *v) {
    if (!v || DYXIsProtectedVideoContainer(v)) return;
    DYXSetForcedHidden(v, NO);
    NSNumber *origA = objc_getAssociatedObject(v, kDYXOrigAlphaKey);
    NSValue *origT = objc_getAssociatedObject(v, kDYXOrigTransformKey);
    NSValue *origF = objc_getAssociatedObject(v, kDYXOrigFrameKey);
    if (origT) v.transform = origT.CGAffineTransformValue;
    else v.transform = CGAffineTransformIdentity;
    if (origA) v.alpha = origA.doubleValue;
    if (origF) {
        CGRect f = origF.CGRectValue;
        if (f.size.width > 0 && f.size.height > 0) v.frame = f;
    }
}

static void DYXApplyTransformToView(UIView *v, DYXElementType t) {
    if (!v || DYXIsProtectedVideoContainer(v)) return;
    if (DYXContainsVideoView(v)) return;

    DYXStore *st = [DYXStore shared];
    NSNumber *origA = objc_getAssociatedObject(v, kDYXOrigAlphaKey);
    if (!origA) {
        origA = @(v.alpha);
        objc_setAssociatedObject(v, kDYXOrigAlphaKey, origA, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSValue *origT = objc_getAssociatedObject(v, kDYXOrigTransformKey);
    if (!origT) {
        origT = [NSValue valueWithCGAffineTransform:v.transform];
        objc_setAssociatedObject(v, kDYXOrigTransformKey, origT, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    CGFloat l = [st left:t], r = [st right:t], u = [st up:t], d = [st down:t];
    CGFloat s = [st scale:t], a = [st alpha:t];
    CGFloat tx = r - l;
    CGFloat ty = d - u;

    if (fabs(tx) < 0.001 && fabs(ty) < 0.001 && fabs(s - 1.0) < 0.001 && fabs(a - 1.0) < 0.001) {
        v.transform = origT.CGAffineTransformValue;
        v.alpha = origA.doubleValue;
    } else {
        CGAffineTransform tr = CGAffineTransformMakeTranslation(tx, ty);
        tr = CGAffineTransformScale(tr, s, s);
        v.transform = tr;
        v.alpha = a;
        gDYXHasAppliedModifications = YES;
    }
}

static void DYXApplyTypeOrGlobal(UIView *v, DYXElementType specific) {
    DYXStore *st = [DYXStore shared];
    if (specific != (DYXElementType)-1 && [st typeHasCustom:specific]) {
        DYXApplyTransformToView(v, specific);
    } else {
        DYXApplyTransformToView(v, DYXElGlobalIcons);
    }
}

static NSString *DYXSafeText(UIView *v) {
    if (!v) return nil;
    if ([v isKindOfClass:[UILabel class]]) return ((UILabel *)v).text;
    if ([v isKindOfClass:[UIButton class]]) return ((UIButton *)v).titleLabel.text;
    if ([v respondsToSelector:@selector(text)]) {
        id t = nil;
        @try { t = [v valueForKey:@"text"]; } @catch (__unused NSException *e) {}
        if ([t isKindOfClass:[NSString class]]) return t;
        if ([t isKindOfClass:[NSAttributedString class]]) return ((NSAttributedString *)t).string;
    }
    return nil;
}

static CGFloat DYXViewCenterXInWindow(UIView *v) {
    UIWindow *w = DYXKeyWindow();
    if (!w) return v.center.x;
    CGPoint p = [v convertPoint:v.center toView:w];
    return p.x;
}

static CGFloat DYXViewCenterYInWindow(UIView *v) {
    UIWindow *w = DYXKeyWindow();
    if (!w) return v.center.y;
    CGPoint p = [v convertPoint:v.center toView:w];
    return p.y;
}

#pragma mark - Event-driven Black Screen Protection

static void DYXRestoreTreeRecursive(UIView *v) {
    if (!v) return;
    if ([v isKindOfClass:[UIView class]]) {
        if (objc_getAssociatedObject(v, kDYXOurHiddenKey) ||
            objc_getAssociatedObject(v, kDYXOrigAlphaKey) ||
            objc_getAssociatedObject(v, kDYXOrigTransformKey) ||
            objc_getAssociatedObject(v, kDYXOrigFrameKey)) {
            DYXRestoreView(v);
            objc_setAssociatedObject(v, kDYXOurHiddenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(v, kDYXOrigHiddenKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(v, kDYXOrigAlphaKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(v, kDYXOrigTransformKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(v, kDYXOrigFrameKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    for (UIView *sub in v.subviews) {
        DYXRestoreTreeRecursive(sub);
    }
}

static void DYXEmergencyRestoreAll(void) {
    if (gDYXEmergencyRestoring) return;
    gDYXEmergencyRestoring = YES;

    dispatch_async(dispatch_get_main_queue(), ^{
        for (UIWindow *w in UIApplication.sharedApplication.windows) {
            DYXRestoreTreeRecursive(w);
        }
        [[DYXStore shared] resetAll];
        gDYXFreeTarget = nil;
        gDYXHasAppliedModifications = NO;
        gDYXEmergencyRestoring = NO;
        [[NSNotificationCenter defaultCenter] postNotificationName:kDYXConfigChanged object:nil];
    });
}

static BOOL DYXCheckBlackScreenRisk(void) {
    UIWindow *win = DYXKeyWindow();
    if (!win) return NO;

    BOOL risk = NO;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:win];
    NSInteger visited = 0;
    while (stack.count > 0 && visited < 1500 && !risk) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        visited++;

        NSString *cls = NSStringFromClass(v.class);

        if ([objc_getAssociatedObject(v, kDYXOurHiddenKey) boolValue]) {
            if (v.bounds.size.width >= win.bounds.size.width * 0.7 &&
                v.bounds.size.height >= win.bounds.size.height * 0.35) {
                risk = YES;
                break;
            }
        }

        if ([cls isEqualToString:@"TTPlayerView"] || [cls isEqualToString:@"TTMetalViewVP"]) {
            if (v.hidden || v.alpha < 0.08 ||
                v.bounds.size.width < 40 || v.bounds.size.height < 40) {
                risk = YES;
                break;
            }
            UIView *cur = v.superview;
            int d = 0;
            while (cur && d < 6) {
                if (cur.hidden || cur.alpha < 0.05) { risk = YES; break; }
                if ([cur isKindOfClass:[UIWindow class]]) break;
                cur = cur.superview;
                d++;
            }
            if (risk) break;
        }

        if ([cls isEqualToString:@"AWEFeedViewCell"]) {
            UIView *cv = nil;
            @try { cv = [v valueForKey:@"contentView"]; } @catch (__unused NSException *e) {}
            if (v.hidden || v.alpha < 0.05 || v.bounds.size.width < 120 || v.bounds.size.height < 120) {
                risk = YES;
                break;
            }
            if (cv && (cv.hidden || cv.alpha < 0.05)) {
                risk = YES;
                break;
            }
        }

        for (UIView *sub in v.subviews) [stack addObject:sub];
    }
    return risk;
}

static void DYXPerformRiskCheck(void) {
    if (gDYXEmergencyRestoring) return;
    if (!gDYXHasAppliedModifications) return;
    if (![[DYXStore shared] enabled]) return;
    if (DYXCheckBlackScreenRisk()) {
        DYXEmergencyRestoreAll();
    }
}

static void DYXScheduleRiskCheck(NSTimeInterval delay) {
    static NSInteger gen = 0;
    gen++;
    NSInteger myGen = gen;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{
        if (myGen != gen) return;
        DYXPerformRiskCheck();
    });
}

#pragma mark - Scan & Apply Engine

static NSArray *DYXCollectSubviewsOfClass(UIView *root, NSString *clsName) {
    NSMutableArray *arr = [NSMutableArray array];
    if (!root) return arr;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:root];
    while (stack.count > 0) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        if ([NSStringFromClass(v.class) isEqualToString:clsName]) {
            [arr addObject:v];
        }
        NSArray *subs = v.subviews;
        for (NSInteger i = (NSInteger)subs.count - 1; i >= 0; i--) {
            [stack addObject:subs[i]];
        }
    }
    return arr;
}

static UIView *DYXFindAncestorContainer(UIView *v, CGFloat maxW, CGFloat maxH) {
    if (!v) return nil;
    UIView *cur = v;
    for (int i = 0; i < 3 && cur.superview; i++) {
        cur = cur.superview;
        if ([cur isKindOfClass:[UIWindow class]]) break;
        NSString *c = NSStringFromClass(cur.class);
        if ([c isEqualToString:@"UITableView"] ||
            [c isEqualToString:@"UICollectionView"] ||
            [c isEqualToString:@"UIScrollView"] ||
            [c isEqualToString:@"AWEFeedViewCell"] ||
            [c isEqualToString:@"AWEFeedTableView"] ||
            [c isEqualToString:@"TTPlayerView"]) {
            break;
        }
        if (DYXContainsVideoView(cur)) break;
        CGFloat w = cur.frame.size.width;
        CGFloat h = cur.frame.size.height;
        if (w >= 16 && h >= 16 && w <= maxW && h <= maxH) {
            return cur;
        }
    }
    return nil;
}

static BOOL DYXIsProgressClass(NSString *cls) {
    return [cls containsString:@"Progress"] || [cls containsString:@"Seek"] ||
           [cls containsString:@"PlaySlider"] || [cls containsString:@"VideoSlider"];
}

static void DYXApplyAvatar(UIView *v) {
    DYXStore *st = [DYXStore shared];
    DYXSetForcedHidden(v, [st cleanMode]);
    DYXApplyTypeOrGlobal(v, DYXElAvatar);
}

static void DYXApplyDesc(UIView *v) {
    DYXStore *st = [DYXStore shared];
    DYXSetForcedHidden(v, [st cleanMode] || [st hideDescMusic]);
    DYXApplyTypeOrGlobal(v, DYXElDesc);
}

static void DYXApplyMusic(UIView *v) {
    DYXStore *st = [DYXStore shared];
    DYXSetForcedHidden(v, [st cleanMode] || [st hideDescMusic]);
    DYXApplyTypeOrGlobal(v, DYXElMusicInfo);
}

static void DYXApplyProgress(UIView *v) {
    DYXStore *st = [DYXStore shared];
    DYXSetForcedHidden(v, [st cleanMode]);
    DYXApplyTypeOrGlobal(v, DYXElProgressBar);
}

static void DYXApplyInteractionStack(UIView *stackView) {
    DYXStore *st = [DYXStore shared];
    BOOL clean = [st cleanMode];
    DYXSetForcedHidden(stackView, clean);
    if (!clean) DYXApplyTypeOrGlobal(stackView, DYXElInteractionStack);

    NSArray *baseViews = DYXCollectSubviewsOfClass(stackView, @"AWEBaseElementView");
    if (baseViews.count == 0) return;

    NSArray *sorted = [baseViews sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat ya = DYXViewCenterYInWindow(a);
        CGFloat yb = DYXViewCenterYInWindow(b);
        if (ya < yb) return NSOrderedAscending;
        if (ya > yb) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    NSInteger count = (NSInteger)sorted.count;
    for (NSInteger i = 0; i < count; i++) {
        UIView *item = sorted[i];
        DYXElementType type = (DYXElementType)-1;

        NSString *foundText = nil;
        NSMutableArray *s2 = [NSMutableArray arrayWithObject:item];
        while (s2.count > 0) {
            UIView *sv = s2.lastObject;
            [s2 removeLastObject];
            NSString *t = DYXSafeText(sv);
            if (t.length > 0) { foundText = t; break; }
            for (UIView *sub in sv.subviews) [s2 addObject:sub];
        }
        NSString *cls = NSStringFromClass(item.class);
        if ((foundText && [foundText containsString:@"收藏"]) || [cls containsString:@"Favorite"]) {
            type = DYXElFavoriteBtn;
        } else if (foundText && [foundText containsString:@"分享"]) {
            type = DYXElShareBtn;
        } else if (foundText && [foundText containsString:@"评论"]) {
            type = DYXElCommentBtn;
        } else if (foundText && [foundText containsString:@"赞"]) {
            type = DYXElLikeBtn;
        } else if (i == 0) {
            type = DYXElLikeBtn;
        } else if (i == 1) {
            type = DYXElCommentBtn;
        } else if (i == 2) {
            type = DYXElFavoriteBtn;
        } else if (i == 3) {
            type = DYXElShareBtn;
        }

        if (type != (DYXElementType)-1) {
            DYXSetForcedHidden(item, clean);
            if (!clean) DYXApplyTypeOrGlobal(item, type);
        }
    }
}

static void DYXApplyTopBarContainer(UIView *bar) {
    DYXStore *st = [DYXStore shared];
    BOOL hideAll = [st cleanMode] || [st hideTopBar];
    DYXSetForcedHidden(bar, hideAll);
    if (!hideAll) DYXApplyTypeOrGlobal(bar, DYXElTopBar);

    NSArray *items = DYXCollectSubviewsOfClass(bar, @"AWEHPTopTabItemView");
    if (items.count == 0) {
        items = DYXCollectSubviewsOfClass(bar, @"AWEHPTopTabItemTextContentView");
    }
    NSArray *sorted = [items sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat xa = DYXViewCenterXInWindow(a);
        CGFloat xb = DYXViewCenterXInWindow(b);
        if (xa < xb) return NSOrderedAscending;
        if (xa > xb) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    NSMutableArray *titles = [NSMutableArray array];
    for (NSInteger i = 0; i < (NSInteger)sorted.count; i++) {
        UIView *item = sorted[i];
        NSString *title = nil;
        NSMutableArray *stk = [NSMutableArray arrayWithObject:item];
        while (stk.count > 0 && !title) {
            UIView *v = stk.lastObject;
            [stk removeLastObject];
            NSString *t = DYXSafeText(v);
            if (t.length > 0) { title = t; break; }
            for (UIView *sub in v.subviews) [stk addObject:sub];
        }
        if (title.length == 0) title = [NSString stringWithFormat:@"频道%ld", (long)(i + 1)];
        [titles addObject:title];

        BOOL hideItem = hideAll || [st topChannelHidden:i];
        DYXSetForcedHidden(item, hideItem);
    }

    gDYXTopChannelTitles = titles.mutableCopy;
}

static void DYXApplyBottomBar(UIView *bar) {
    DYXStore *st = [DYXStore shared];
    BOOL hideAll = [st cleanMode] || [st hideBottomBar];
    DYXSetForcedHidden(bar, hideAll);
    if (hideAll) return;

    NSMutableArray *candidates = [NSMutableArray array];
    NSMutableArray *stack = [NSMutableArray arrayWithObject:bar];
    while (stack.count > 0) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        NSString *cls = NSStringFromClass(v.class);
        if ([cls containsString:@"AWENormalModeTabBarGeneralButton"] ||
            [cls containsString:@"AWENormalModeTabBarGeneralPlusInnerButton"]) {
            if (v.frame.size.width >= 20 && v.frame.size.height >= 20) {
                [candidates addObject:v];
            }
        }
        for (UIView *sub in v.subviews) [stack addObject:sub];
    }

    NSMutableArray *filtered = [NSMutableArray array];
    for (UIView *v in candidates) {
        BOOL contained = NO;
        for (UIView *other in candidates) {
            if (other != v && [v isDescendantOfView:other]) {
                contained = YES;
                break;
            }
        }
        if (!contained) [filtered addObject:v];
    }

    NSArray *sorted = [filtered sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat xa = DYXViewCenterXInWindow(a);
        CGFloat xb = DYXViewCenterXInWindow(b);
        if (xa < xb) return NSOrderedAscending;
        if (xa > xb) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    DYXElementType types[5] = {
        DYXElBottomHome,
        DYXElBottomFriends,
        DYXElBottomPlus,
        DYXElBottomMessages,
        DYXElBottomMe
    };

    NSInteger n = MIN((NSInteger)sorted.count, 5);
    for (NSInteger i = 0; i < n; i++) {
        UIView *slot = sorted[i];
        DYXSetForcedHidden(slot, NO);
        DYXApplyTypeOrGlobal(slot, types[i]);
    }
}

static void DYXApplyPaitongkuanAndRelated(UIView *root) {
    DYXStore *st = [DYXStore shared];
    BOOL hidePTK = [st cleanMode] || [st hidePaitongkuan];
    BOOL hideRS = [st cleanMode] || [st hideRelatedSearch];

    NSMutableArray *stack = [NSMutableArray arrayWithObject:root];
    while (stack.count > 0) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        NSString *cls = NSStringFromClass(v.class);

        if ([cls isEqualToString:@"AWEFeedVideoButton"] ||
            [cls isEqualToString:@"AWEFeedVideoButtonContainerView"]) {
            DYXSetForcedHidden(v, hidePTK);
        } else {
            NSString *t = DYXSafeText(v);
            if (t.length > 0 && [t isEqualToString:@"拍同款"]) {
                UIView *c = DYXFindAncestorContainer(v, 120, 120);
                DYXSetForcedHidden(c ?: v, hidePTK);
            } else if (t.length > 0 &&
                       ([t containsString:@"相关搜索"] ||
                        [t containsString:@"大家都在搜"] ||
                        [t containsString:@"猜你想搜"])) {
                UIView *c = DYXFindAncestorContainer(v, 400, 90);
                DYXSetForcedHidden(c ?: v, hideRS);
            }
        }

        if ([cls containsString:@"RelatedSearch"] || [cls containsString:@"SearchRecommend"]) {
            DYXSetForcedHidden(v, hideRS);
        }

        for (UIView *sub in v.subviews) [stack addObject:sub];
    }
}

static void DYXHandleNicknameInProfileContainer(UIView *container) {
    DYXStore *st = [DYXStore shared];
    BOOL hide = [st cleanMode] || [st hideDescMusic];

    UIView *nickLabel = nil;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:container];
    while (stack.count > 0) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        NSString *t = DYXSafeText(v);
        if (t.length > 0 && ![t isEqualToString:@"关注"] && ![t isEqualToString:@"已关注"] &&
            ![t isEqualToString:@"直播中"] && ![t containsString:@"你的关注"]) {
            if ([v isKindOfClass:[UILabel class]] || [v respondsToSelector:@selector(text)]) {
                if (t.length >= 2) {
                    nickLabel = v;
                    break;
                }
            }
        }
        for (UIView *sub in v.subviews) [stack addObject:sub];
    }

    if (nickLabel) {
        DYXSetForcedHidden(nickLabel, hide);
        DYXApplyTypeOrGlobal(nickLabel, DYXElNickname);
    }
}

static BOOL DYXShouldTreatAsGlobalIcon(UIView *v) {
    if (!v) return NO;
    NSString *cls = NSStringFromClass(v.class);
    if (cls.length == 0 || [cls hasPrefix:@"DYX"]) return NO;
    if (DYXIsProtectedVideoContainer(v) || DYXContainsVideoView(v)) return NO;

    CGFloat w = v.frame.size.width;
    CGFloat h = v.frame.size.height;
    if (w < 2 || h < 2) return NO;
    if (w > 280 || h > 180) return NO;

    if (DYXIsProgressClass(cls)) return YES;
    if ([v isKindOfClass:[UIImageView class]]) return YES;
    if ([v isKindOfClass:[UIButton class]]) return YES;
    if ([v isKindOfClass:[UILabel class]]) return YES;
    if ([cls isEqualToString:@"YYLabel"]) return YES;
    if ([cls containsString:@"Badge"] || [cls containsString:@"Icon"] || [cls containsString:@"Count"]) return YES;
    return NO;
}

static void DYXApplyGlobalIconsToTree(UIView *v, BOOL insideHandled) {
    if (!v) return;
    NSString *cls = NSStringFromClass(v.class);
    if (cls.length == 0 || [cls hasPrefix:@"DYX"]) return;
    if (DYXIsProtectedVideoContainer(v)) return;

    if ([cls isEqualToString:@"TTPlayerView"] || [cls isEqualToString:@"TTMetalViewVP"]) {
        return;
    }

    BOOL handled = insideHandled;
    if ([cls isEqualToString:@"AWEElementStackView"] ||
        [cls isEqualToString:@"AWEFeedTopBarContainer"] ||
        [cls isEqualToString:@"AWENormalModeTabBar"] ||
        [cls isEqualToString:@"AWEPlayInteractionUserProfileContainerView"] ||
        [cls isEqualToString:@"AWEPlayInteractionUserProfilePictureView"] ||
        [cls isEqualToString:@"AWEPlayInteractionDescriptionLabel"] ||
        [cls isEqualToString:@"AWEPlayInteractionSingleSongMusicStyleView"] ||
        [cls isEqualToString:@"AWEPlayInteractionFollowPromptView"]) {
        handled = YES;
    }

    if (!handled && DYXShouldTreatAsGlobalIcon(v)) {
        if (v != gDYXFreeTarget) {
            DYXApplyTransformToView(v, DYXElGlobalIcons);
        }
    }

    for (UIView *sub in v.subviews) {
        DYXApplyGlobalIconsToTree(sub, handled);
    }
}

static void DYXScanTree(UIView *v) {
    if (!v) return;
    NSString *cls = NSStringFromClass(v.class);
    if (cls.length == 0) return;
    if ([cls hasPrefix:@"DYX"]) return;

    DYXStore *st = [DYXStore shared];
    if (![st enabled]) {
        DYXRestoreView(v);
        for (UIView *sub in v.subviews) DYXScanTree(sub);
        return;
    }

    if ([cls isEqualToString:@"AWEPlayInteractionUserProfilePictureView"]) {
        DYXApplyAvatar(v);
    } else if ([cls isEqualToString:@"AWEPlayInteractionDescriptionLabel"]) {
        DYXApplyDesc(v);
    } else if ([cls isEqualToString:@"AWEElementStackView"]) {
        DYXApplyInteractionStack(v);
    } else if ([cls isEqualToString:@"AWEFeedTopBarContainer"]) {
        DYXApplyTopBarContainer(v);
    } else if ([cls isEqualToString:@"AWENormalModeTabBar"]) {
        DYXApplyBottomBar(v);
    } else if ([cls isEqualToString:@"AWEPlayInteractionUserProfileContainerView"]) {
        DYXHandleNicknameInProfileContainer(v);
    } else if ([cls isEqualToString:@"AWEPlayInteractionSingleSongMusicStyleView"] ||
               [cls isEqualToString:@"AWEPlayInteractionFollowPromptView"]) {
        DYXApplyMusic(v);
    } else if (DYXIsProgressClass(cls)) {
        DYXApplyProgress(v);
    }

    for (UIView *sub in v.subviews) {
        DYXScanTree(sub);
    }
}

static void DYXScanAllWindowsNow(void) {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            DYXScanAllWindowsNow();
        });
        return;
    }
    if (gDYXEmergencyRestoring) return;

    DYXStore *st = [DYXStore shared];
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        DYXScanTree(w);
        if ([st enabled]) {
            DYXApplyGlobalIconsToTree(w, NO);
        }
        DYXApplyPaitongkuanAndRelated(w);
        DYXApplyFullscreenToHierarchy(w);
    }

    if ([st enabled] && gDYXFreeTarget && [st typeHasCustom:DYXElFreeTarget]) {
        UIView *t = gDYXFreeTarget;
        if (t && !DYXIsProtectedVideoContainer(t)) {
            DYXApplyTransformToView(t, DYXElFreeTarget);
        }
    }

    DYXUpdatePickGesture();

    if (gDYXPanelRef && [gDYXPanelRef respondsToSelector:@selector(refreshChannelButtons)]) {
        [(id<DYXFloatPanelRefreshable>)gDYXPanelRef refreshChannelButtons];
    }
    if (gDYXPanelRef && [gDYXPanelRef respondsToSelector:@selector(updatePickLabel)]) {
        [(id<DYXFloatPanelRefreshable>)gDYXPanelRef updatePickLabel];
    }

    if (gDYXHasAppliedModifications) {
        DYXScheduleRiskCheck(0.15);
    }
}

static void DYXScheduleScan(void) {
    static CFAbsoluteTime last = 0;
    CFAbsoluteTime now = CFAbsoluteTimeGetCurrent();
    if (now - last < 0.2) return;
    last = now;
    DYXScanAllWindowsNow();
}

#pragma mark - Fullscreen Playback

static void DYXApplyFullscreenToHierarchy(UIView *root) {
    DYXStore *st = [DYXStore shared];
    BOOL fs = [st enabled] && [st fullscreenPlay];

    NSMutableArray *stack = [NSMutableArray arrayWithObject:root];
    while (stack.count > 0) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        NSString *cls = NSStringFromClass(v.class);

        if ([cls isEqualToString:@"AWEFeedViewCell"] ||
            [cls isEqualToString:@"TTPlayerView"]) {
            NSValue *origVal = objc_getAssociatedObject(v, kDYXOrigFrameKey);
            if (fs) {
                if (!origVal) {
                    origVal = [NSValue valueWithCGRect:v.frame];
                    objc_setAssociatedObject(v, kDYXOrigFrameKey, origVal, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                }
                UIWindow *win = DYXKeyWindow();
                CGRect full = win ? win.bounds : UIScreen.mainScreen.bounds;
                if ([cls isEqualToString:@"AWEFeedViewCell"]) {
                    v.frame = full;
                    if ([v respondsToSelector:NSSelectorFromString(@"contentView")]) {
                        UIView *cv = [v valueForKey:@"contentView"];
                        if ([cv isKindOfClass:[UIView class]]) cv.frame = v.bounds;
                    }
                } else {
                    UIView *sv = v.superview;
                    v.frame = sv ? sv.bounds : full;
                }
                gDYXHasAppliedModifications = YES;
            } else if (origVal) {
                v.frame = origVal.CGRectValue;
                objc_setAssociatedObject(v, kDYXOrigFrameKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }

        for (UIView *sub in v.subviews) [stack addObject:sub];
    }
}

#pragma mark - Floating Panel UI (moved before GestureProxy)

@interface DYXFloatPanelView : UIView <DYXFloatPanelRefreshable> {
    DYXElementType _current;
    UIScrollView *_tabScroll;
    NSMutableArray *_tabBtns;
    UISlider *_sLeft, *_sRight, *_sUp, *_sDown, *_sScale, *_sAlpha;
    UILabel *_lLeft, *_lRight, *_lUp, *_lDown, *_lScale, *_lAlpha;
    UILabel *_pickLabel;
    UILabel *_statusLabel;
    UIScrollView *_switchScroll;
    NSMutableArray *_topChannelBtns;
    CGPoint _lastPanPoint;
}
+ (instancetype)sharedPanel;
- (void)refreshChannelButtons;
- (void)updatePickLabel;
- (void)showStatus:(NSString *)msg;
@end

@implementation DYXFloatPanelView

+ (instancetype)sharedPanel {
    if (gDYXPanelRef) return gDYXPanelRef;
    DYXFloatPanelView *p = [[DYXFloatPanelView alloc] initWithFrame:CGRectMake(8, 84, 330, 540)];
    gDYXPanelRef = p;
    return p;
}

- (NSArray *)tabTitles {
    return @[@"头像", @"昵称", @"文案", @"互动栏", @"点赞", @"评论", @"收藏", @"分享",
             @"顶栏", @"底栏首页", @"底栏朋友", @"底栏+", @"底栏消息", @"底栏我",
             @"音乐", @"进度条", @"全局图标", @"自由选中"];
}

- (void)showStatus:(NSString *)msg {
    _statusLabel.text = msg;
}

- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        self.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.92];
        self.layer.cornerRadius = 18;
        self.layer.borderWidth = 1;
        self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.22].CGColor;
        self.clipsToBounds = YES;
        _tabBtns = [NSMutableArray array];
        _topChannelBtns = [NSMutableArray array];

        UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, frame.size.width, 40)];
        header.backgroundColor = [UIColor colorWithWhite:0.2 alpha:0.9];
        [self addSubview:header];

        UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(12, 10, 180, 20)];
        title.text = @"X 样式悬浮调参";
        title.textColor = UIColor.whiteColor;
        title.font = [UIFont boldSystemFontOfSize:14];
        [header addSubview:title];

        UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        closeBtn.frame = CGRectMake(frame.size.width - 36, 6, 28, 28);
        [closeBtn setTitle:@"×" forState:UIControlStateNormal];
        [closeBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        closeBtn.titleLabel.font = [UIFont systemFontOfSize:20];
        [closeBtn addTarget:self action:@selector(closePanel) forControlEvents:UIControlEventTouchUpInside];
        [header addSubview:closeBtn];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(headerPan:)];
        [header addGestureRecognizer:pan];

        CGFloat y = 44;
        _tabScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, y, frame.size.width, 34)];
        _tabScroll.showsHorizontalScrollIndicator = NO;
        [self addSubview:_tabScroll];

        NSArray *titles = [self tabTitles];
        CGFloat tx = 8;
        for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
            UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
            CGFloat w = [titles[i] length] * 14 + 16;
            b.frame = CGRectMake(tx, 2, w, 28);
            b.layer.cornerRadius = 14;
            [b setTitle:titles[i] forState:UIControlStateNormal];
            b.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
            b.tag = i;
            [b addTarget:self action:@selector(tabTap:) forControlEvents:UIControlEventTouchUpInside];
            [_tabScroll addSubview:b];
            [_tabBtns addObject:b];
            tx += w + 6;
        }
        _tabScroll.contentSize = CGSizeMake(tx, 34);

        CGFloat sy = y + 38;
        UILabel *tmpL = nil;

        _sLeft = [self addSliderRowAt:&sy title:@"左移" min:0 max:1000 valueLabel:&tmpL]; _lLeft = tmpL; tmpL = nil;
        _sRight = [self addSliderRowAt:&sy title:@"右移" min:0 max:1000 valueLabel:&tmpL]; _lRight = tmpL; tmpL = nil;
        _sUp = [self addSliderRowAt:&sy title:@"上移" min:0 max:1000 valueLabel:&tmpL]; _lUp = tmpL; tmpL = nil;
        _sDown = [self addSliderRowAt:&sy title:@"下移" min:0 max:1000 valueLabel:&tmpL]; _lDown = tmpL; tmpL = nil;
        _sScale = [self addSliderRowAt:&sy title:@"缩放" min:0.2 max:3.0 valueLabel:&tmpL]; _lScale = tmpL; tmpL = nil;
        _sAlpha = [self addSliderRowAt:&sy title:@"透明" min:0.0 max:1.0 valueLabel:&tmpL]; _lAlpha = tmpL; tmpL = nil;

        UIButton *resetCur = [self smallBtnAt:CGRectMake(8, sy + 2, 64, 25) title:@"重置当前" action:@selector(resetCurrent)];
        [self addSubview:resetCur];
        UIButton *resetAll = [self smallBtnAt:CGRectMake(76, sy + 2, 64, 25) title:@"全部重置" action:@selector(resetAllAction)];
        [self addSubview:resetAll];
        UIButton *clearPick = [self smallBtnAt:CGRectMake(144, sy + 2, 64, 25) title:@"清除目标" action:@selector(clearPickTarget)];
        [self addSubview:clearPick];

        UIButton *expBtn = [self smallBtnAt:CGRectMake(8, sy + 30, 96, 25) title:@"一键导出配置" action:@selector(exportConfigAction)];
        [self addSubview:expBtn];
        UIButton *impBtn = [self smallBtnAt:CGRectMake(110, sy + 30, 96, 25) title:@"一键恢复配置" action:@selector(importConfigAction)];
        [self addSubview:impBtn];
        UIButton *clipBtn = [self smallBtnAt:CGRectMake(212, sy + 30, 96, 25) title:@"从剪贴板恢复" action:@selector(importFromClipboardAction)];
        [self addSubview:clipBtn];

        _pickLabel = [[UILabel alloc] initWithFrame:CGRectMake(10, sy + 58, frame.size.width - 20, 15)];
        _pickLabel.textColor = [UIColor colorWithWhite:1 alpha:0.75];
        _pickLabel.font = [UIFont systemFontOfSize:10];
        _pickLabel.text = @"自由选中: 未选中";
        [self addSubview:_pickLabel];

        _statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(10, sy + 74, frame.size.width - 20, 15)];
        _statusLabel.textColor = [UIColor colorWithRed:0.4 green:0.9 blue:0.6 alpha:1];
        _statusLabel.font = [UIFont systemFontOfSize:10];
        _statusLabel.text = @"双指长按呼出/收起；X球已隐藏";
        [self addSubview:_statusLabel];

        _switchScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, sy + 94, frame.size.width, frame.size.height - (sy + 94))];
        [self addSubview:_switchScroll];

        NSArray *switchTitles = @[
            @"清屏模式",
            @"隐藏顶栏整体",
            @"隐藏底栏整体",
            @"隐藏文案/音乐",
            @"隐藏「拍同款」",
            @"隐藏「相关搜索」",
            @"全屏播放",
            @"点选图标自由微调"
        ];
        CGFloat swy = 4;
        DYXStore *st = [DYXStore shared];
        BOOL vals[8] = {
            [st cleanMode], [st hideTopBar], [st hideBottomBar], [st hideDescMusic],
            [st hidePaitongkuan], [st hideRelatedSearch], [st fullscreenPlay],
            [st pickMode]
        };
        for (NSInteger i = 0; i < 8; i++) {
            UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(12, swy, 200, 24)];
            lab.text = switchTitles[i];
            lab.textColor = UIColor.whiteColor;
            lab.font = [UIFont systemFontOfSize:13];
            [_switchScroll addSubview:lab];

            UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(frame.size.width - 60, swy - 2, 50, 28)];
            sw.on = vals[i];
            sw.tag = 200 + i;
            sw.transform = CGAffineTransformMakeScale(0.8, 0.8);
            [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
            [_switchScroll addSubview:sw];
            swy += 32;
        }

        UILabel *chLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, swy + 4, 160, 20)];
        chLabel.text = @"顶栏频道隐藏：";
        chLabel.textColor = [UIColor colorWithWhite:1 alpha:0.75];
        chLabel.font = [UIFont systemFontOfSize:12];
        [_switchScroll addSubview:chLabel];
        swy += 28;

        _switchScroll.contentSize = CGSizeMake(frame.size.width, swy + 40);

        [self selectType:DYXElAvatar];
        [self refreshChannelButtons];
        [self updatePickLabel];
    }
    return self;
}

- (UIButton *)smallBtnAt:(CGRect)frame title:(NSString *)title action:(SEL)action {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
    b.frame = frame;
    b.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
    b.layer.cornerRadius = 12;
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    b.titleLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightMedium];
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}

- (void)closePanel { self.hidden = YES; }

- (void)headerPan:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) _lastPanPoint = self.center;
    CGPoint tr = [pan translationInView:self.superview];
    self.center = CGPointMake(_lastPanPoint.x + tr.x, _lastPanPoint.y + tr.y);
}

- (UISlider *)addSliderRowAt:(CGFloat *)y title:(NSString *)title min:(CGFloat)mn max:(CGFloat)mx valueLabel:(UILabel **)outLabel {
    UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(12, *y + 6, 46, 20)];
    lab.text = title;
    lab.textColor = [UIColor colorWithWhite:1 alpha:0.9];
    lab.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [self addSubview:lab];

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(58, *y + 2, self.bounds.size.width - 118, 28)];
    sl.minimumValue = mn;
    sl.maximumValue = mx;
    [sl addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [self addSubview:sl];

    UILabel *val = [[UILabel alloc] initWithFrame:CGRectMake(self.bounds.size.width - 56, *y + 6, 48, 20)];
    val.textAlignment = NSTextAlignmentRight;
    val.textColor = UIColor.whiteColor;
    val.font = [UIFont monospacedDigitSystemFontOfSize:11 weight:UIFontWeightMedium];
    [self addSubview:val];
    if (outLabel) *outLabel = val;

    *y += 34;
    return sl;
}

- (void)selectType:(DYXElementType)t {
    _current = t;
    for (UIButton *b in _tabBtns) {
        BOOL sel = (b.tag == t);
        b.backgroundColor = sel ? UIColor.whiteColor : [UIColor colorWithWhite:1 alpha:0.14];
        [b setTitleColor:(sel ? UIColor.blackColor : UIColor.whiteColor) forState:UIControlStateNormal];
    }
    DYXStore *st = [DYXStore shared];
    _sLeft.value = [st left:t];
    _sRight.value = [st right:t];
    _sUp.value = [st up:t];
    _sDown.value = [st down:t];
    _sScale.value = [st scale:t];
    _sAlpha.value = [st alpha:t];
    [self updateValueLabels];
}

- (void)updateValueLabels {
    _lLeft.text = [NSString stringWithFormat:@"%.0f", _sLeft.value];
    _lRight.text = [NSString stringWithFormat:@"%.0f", _sRight.value];
    _lUp.text = [NSString stringWithFormat:@"%.0f", _sUp.value];
    _lDown.text = [NSString stringWithFormat:@"%.0f", _sDown.value];
    _lScale.text = [NSString stringWithFormat:@"%.0f%%", _sScale.value * 100];
    _lAlpha.text = [NSString stringWithFormat:@"%.0f%%", _sAlpha.value * 100];
}

- (void)updatePickLabel {
    NSString *name = gDYXFreeTarget ? NSStringFromClass(gDYXFreeTarget.class) : @"未选中";
    if (name.length > 42) name = [name substringToIndex:42];
    _pickLabel.text = [NSString stringWithFormat:@"自由选中: %@", name];
}

- (void)sliderChanged:(UISlider *)sl {
    DYXStore *st = [DYXStore shared];
    if (sl == _sLeft) [st setLeft:sl.value type:_current];
    else if (sl == _sRight) [st setRight:sl.value type:_current];
    else if (sl == _sUp) [st setUp:sl.value type:_current];
    else if (sl == _sDown) [st setDown:sl.value type:_current];
    else if (sl == _sScale) [st setScale:sl.value type:_current];
    else if (sl == _sAlpha) [st setAlpha:sl.value type:_current];
    [self updateValueLabels];
    DYXScanAllWindowsNow();
}

- (void)tabTap:(UIButton *)b {
    [self selectType:(DYXElementType)b.tag];
    if ((DYXElementType)b.tag == DYXElFreeTarget) [self updatePickLabel];
}

- (void)resetCurrent {
    [[DYXStore shared] resetType:_current];
    [self selectType:_current];
    DYXScanAllWindowsNow();
}

- (void)resetAllAction {
    [[DYXStore shared] resetAll];
    gDYXFreeTarget = nil;
    [self selectType:DYXElAvatar];
    [self updatePickLabel];
    DYXScanAllWindowsNow();
}

- (void)clearPickTarget {
    gDYXFreeTarget = nil;
    [[DYXStore shared] resetType:DYXElFreeTarget];
    [self updatePickLabel];
    DYXScanAllWindowsNow();
}

- (void)exportConfigAction {
    NSDictionary *dict = [[DYXStore shared] exportDict];
    NSError *err = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:NSJSONWritingPrettyPrinted error:&err];
    if (!data || err) {
        [self showStatus:@"导出失败: 序列化错误"];
        return;
    }
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *path = [docs stringByAppendingPathComponent:kDYXExportFileName];
    BOOL ok = [data writeToFile:path atomically:YES];
    NSString *jsonStr = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (jsonStr.length > 0) {
        UIPasteboard.generalPasteboard.string = jsonStr;
    }
    if (ok) {
        [self showStatus:@"已导出文件并复制到剪贴板"];
    } else {
        [self showStatus:@"文件写入失败，已复制到剪贴板"];
    }
}

- (BOOL)applyImportedData:(NSData *)data source:(NSString *)src {
    if (!data) return NO;
    NSError *err = nil;
    id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:&err];
    if (![obj isKindOfClass:[NSDictionary class]]) return NO;
    BOOL ok = [[DYXStore shared] importDict:obj];
    if (ok) {
        [self selectType:_current];
        [self refreshChannelButtons];
        [self updatePickLabel];
        [self showStatus:[NSString stringWithFormat:@"已从%@恢复配置", src]];
    }
    return ok;
}

- (void)importConfigAction {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    NSString *path = [docs stringByAppendingPathComponent:kDYXExportFileName];
    NSData *fileData = [NSData dataWithContentsOfFile:path];
    if ([self applyImportedData:fileData source:@"文件"]) {
        DYXScanAllWindowsNow();
        return;
    }
    NSString *str = UIPasteboard.generalPasteboard.string;
    if (str.length > 0) {
        NSData *clipData = [str dataUsingEncoding:NSUTF8StringEncoding];
        if ([self applyImportedData:clipData source:@"剪贴板"]) {
            DYXScanAllWindowsNow();
            return;
        }
    }
    [self showStatus:@"恢复失败: 无有效配置文件"];
}

- (void)importFromClipboardAction {
    NSString *str = UIPasteboard.generalPasteboard.string;
    if (str.length == 0) {
        [self showStatus:@"剪贴板为空"];
        return;
    }
    NSData *data = [str dataUsingEncoding:NSUTF8StringEncoding];
    if ([self applyImportedData:data source:@"剪贴板"]) {
        DYXScanAllWindowsNow();
    } else {
        [self showStatus:@"剪贴板内容不是有效配置"];
    }
}

- (void)switchChanged:(UISwitch *)sw {
    DYXStore *st = [DYXStore shared];
    NSInteger idx = sw.tag - 200;
    if (idx == 0) [st setCleanMode:sw.on];
    else if (idx == 1) [st setHideTopBar:sw.on];
    else if (idx == 2) [st setHideBottomBar:sw.on];
    else if (idx == 3) [st setHideDescMusic:sw.on];
    else if (idx == 4) [st setHidePaitongkuan:sw.on];
    else if (idx == 5) [st setHideRelatedSearch:sw.on];
    else if (idx == 6) [st setFullscreenPlay:sw.on];
    else if (idx == 7) {
        [st setPickMode:sw.on];
        DYXUpdatePickGesture();
    }
    DYXScanAllWindowsNow();
    DYXScheduleRiskCheck(0.15);
}

- (void)refreshChannelButtons {
    if (!_switchScroll) return;
    for (UIButton *b in _topChannelBtns) [b removeFromSuperview];
    [_topChannelBtns removeAllObjects];

    NSArray *titles = gDYXTopChannelTitles;
    if (titles.count == 0) {
        titles = @[@"频道1", @"频道2", @"频道3", @"频道4", @"频道5", @"频道6"];
    }

    CGFloat baseY = 0;
    for (UIView *v in _switchScroll.subviews) {
        if ([v isKindOfClass:[UISwitch class]]) {
            baseY = MAX(baseY, CGRectGetMaxY(v.frame));
        }
    }
    CGFloat y = baseY + 16;
    CGFloat x = 10;
    DYXStore *st = [DYXStore shared];
    for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
        NSString *t = titles[i];
        CGFloat w = [t length] * 14 + 18;
        if (x + w > self.bounds.size.width - 8) {
            x = 10;
            y += 30;
        }
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        b.frame = CGRectMake(x, y, w, 26);
        b.layer.cornerRadius = 13;
        BOOL hidden = [st topChannelHidden:i];
        b.backgroundColor = hidden ? [UIColor colorWithRed:0.8 green:0.2 blue:0.2 alpha:0.85]
                                   : [UIColor colorWithWhite:1 alpha:0.16];
        [b setTitle:t forState:UIControlStateNormal];
        [b setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
        b.tag = 1000 + i;
        [b addTarget:self action:@selector(channelTap:) forControlEvents:UIControlEventTouchUpInside];
        [_switchScroll addSubview:b];
        [_topChannelBtns addObject:b];
        x += w + 6;
    }
    _switchScroll.contentSize = CGSizeMake(self.bounds.size.width, y + 40);
}

- (void)channelTap:(UIButton *)b {
    NSInteger idx = b.tag - 1000;
    DYXStore *st = [DYXStore shared];
    BOOL cur = [st topChannelHidden:idx];
    [st setTopChannelHidden:!cur index:idx];
    [self refreshChannelButtons];
    DYXScanAllWindowsNow();
}

@end

#pragma mark - Picking

static BOOL DYXViewOrAncestorIsPlugin(UIView *v) {
    UIView *cur = v;
    for (int i = 0; i < 6 && cur; i++) {
        NSString *cls = NSStringFromClass(cur.class);
        if ([cls hasPrefix:@"DYX"]) return YES;
        cur = cur.superview;
    }
    return NO;
}

static UIView *DYXPickTargetAtPoint(CGPoint pt) {
    NSArray *wins = UIApplication.sharedApplication.windows;
    for (NSInteger i = (NSInteger)wins.count - 1; i >= 0; i--) {
        UIWindow *w = wins[i];
        if (!w.isHidden && w.alpha > 0.01 && CGRectContainsPoint(w.bounds, pt)) {
            UIView *hit = [w hitTest:pt withEvent:nil];
            if (!hit) continue;
            if (DYXViewOrAncestorIsPlugin(hit)) continue;
            if (DYXIsProtectedVideoContainer(hit)) return nil;

            UIView *cur = hit;
            for (int depth = 0; depth < 4 && cur; depth++) {
                if (DYXViewOrAncestorIsPlugin(cur)) return nil;
                if (!DYXIsProtectedVideoContainer(cur) && !DYXContainsVideoView(cur)) {
                    NSString *cls = NSStringFromClass(cur.class);
                    BOOL candidate = NO;
                    if ([cur isKindOfClass:[UIImageView class]] ||
                        [cur isKindOfClass:[UIButton class]] ||
                        [cur isKindOfClass:[UILabel class]] ||
                        [cls isEqualToString:@"YYLabel"] ||
                        DYXIsProgressClass(cls) ||
                        [cls isEqualToString:@"AWEBaseElementView"] ||
                        [cls containsString:@"TabItemView"] ||
                        [cls containsString:@"TabBarGeneralButton"]) {
                        candidate = YES;
                    }
                    if (candidate && cur.frame.size.width >= 4 && cur.frame.size.height >= 4 &&
                        cur.frame.size.width <= 440 && cur.frame.size.height <= 300) {
                        return cur;
                    }
                }
                cur = cur.superview;
            }
            return nil;
        }
    }
    return nil;
}

@interface DYXGestureProxy : NSObject <UIGestureRecognizerDelegate>
+ (instancetype)shared;
- (void)handleTwoFinger:(UILongPressGestureRecognizer *)lp;
- (void)handlePickTap:(UITapGestureRecognizer *)tap;
@end

@implementation DYXGestureProxy
+ (instancetype)shared {
    static DYXGestureProxy *p;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ p = [DYXGestureProxy new]; });
    return p;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
    return YES;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldReceiveTouch:(UITouch *)touch {
    if (DYXViewOrAncestorIsPlugin(touch.view)) return NO;
    return YES;
}
- (void)handleTwoFinger:(UILongPressGestureRecognizer *)lp {
    if (lp.state != UIGestureRecognizerStateBegan) return;
    UIWindow *win = DYXKeyWindow();
    if (!win) return;
    DYXFloatPanelView *panel = [DYXFloatPanelView sharedPanel];
    if (panel.superview != win) [win addSubview:panel];
    panel.hidden = !panel.hidden;
    if (!panel.hidden) {
        [win bringSubviewToFront:panel];
        [panel refreshChannelButtons];
        [panel updatePickLabel];
        DYXScanAllWindowsNow();
    }
}
- (void)handlePickTap:(UITapGestureRecognizer *)tap {
    if (![[DYXStore shared] pickMode]) return;
    UIWindow *win = tap.view.window;
    if (!win) return;
    CGPoint pt = [tap locationInView:win];
    UIView *target = DYXPickTargetAtPoint(pt);
    if (target) {
        gDYXFreeTarget = target;
        DYXScanAllWindowsNow();
    }
}
@end

static void DYXEnsurePickGestureOnWindow(UIWindow *w) {
    if (!w) return;
    UITapGestureRecognizer *tap = objc_getAssociatedObject(w, kDYXPickTapKey);
    if (!tap) {
        tap = [[UITapGestureRecognizer alloc] initWithTarget:[DYXGestureProxy shared]
                                                      action:@selector(handlePickTap:)];
        tap.numberOfTapsRequired = 1;
        tap.delegate = [DYXGestureProxy shared];
        tap.cancelsTouchesInView = YES;
        [w addGestureRecognizer:tap];
        objc_setAssociatedObject(w, kDYXPickTapKey, tap, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    BOOL enabled = [[DYXStore shared] enabled] && [[DYXStore shared] pickMode];
    tap.enabled = enabled;
}

static void DYXUpdatePickGesture(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        for (UIWindow *w in UIApplication.sharedApplication.windows) {
            DYXEnsurePickGestureOnWindow(w);
        }
    });
}

#pragma mark - Hidden Floating Anchor & Gestures

static const NSInteger kDYXFloatTag = 0xD7A1001;
static UILongPressGestureRecognizer *gDYXTwoFingerLP = nil;

@interface DYXFloatingButton : UIButton
@end

@implementation DYXFloatingButton
- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        self.hidden = YES;
        self.alpha = 0.0;
        self.userInteractionEnabled = NO;
    }
    return self;
}
@end

static void DYXInstallHiddenAnchor(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *w = DYXKeyWindow();
        if (!w) return;
        if (![w viewWithTag:kDYXFloatTag]) {
            DYXFloatingButton *btn = [[DYXFloatingButton alloc] initWithFrame:CGRectMake(w.bounds.size.width - 58, 140, 44, 44)];
            btn.tag = kDYXFloatTag;
            btn.hidden = YES;
            [w addSubview:btn];
        }
        DYXUpdateTwoFingerGesture();
        DYXUpdatePickGesture();
    });
}

static void DYXUpdateTwoFingerGesture(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *w = DYXKeyWindow();
        if (!w) return;
        if (!gDYXTwoFingerLP) {
            gDYXTwoFingerLP = [[UILongPressGestureRecognizer alloc] initWithTarget:[DYXGestureProxy shared]
                                                                           action:@selector(handleTwoFinger:)];
            gDYXTwoFingerLP.numberOfTouchesRequired = 2;
            gDYXTwoFingerLP.minimumPressDuration = 0.5;
            gDYXTwoFingerLP.cancelsTouchesInView = NO;
            gDYXTwoFingerLP.delegate = [DYXGestureProxy shared];
            [w addGestureRecognizer:gDYXTwoFingerLP];
        }
        gDYXTwoFingerLP.enabled = YES;
    });
}

#pragma mark - Swizzles

static IMP gOrigWindowDidAddSubview = NULL;
static IMP gOrigViewDidMoveToWindow = NULL;
static IMP gOrigFeedTableViewLayout = NULL;
static IMP gOrigFeedViewCellLayout = NULL;
static IMP gOrigTTPlayerViewLayout = NULL;

static void DYXHooked_didAddSubview(id self, SEL _cmd, UIView *subview) {
    if (gOrigWindowDidAddSubview) ((void (*)(id, SEL, UIView *))gOrigWindowDidAddSubview)(self, _cmd, subview);
    DYXScheduleScan();
}

static void DYXHooked_didMoveToWindow(id self, SEL _cmd) {
    if (gOrigViewDidMoveToWindow) ((void (*)(id, SEL))gOrigViewDidMoveToWindow)(self, _cmd);
    NSString *cls = NSStringFromClass([self class]);
    if ([cls containsString:@"AWE"] || [cls containsString:@"Feed"] ||
        [cls containsString:@"TabBar"] || [cls containsString:@"Player"] ||
        [cls containsString:@"Progress"]) {
        DYXScheduleScan();
    }
}

static void DYXHooked_feedTableLayout(id self, SEL _cmd) {
    if (gOrigFeedTableViewLayout) ((void (*)(id, SEL))gOrigFeedTableViewLayout)(self, _cmd);
    if ([[DYXStore shared] enabled] && [[DYXStore shared] fullscreenPlay]) DYXScheduleScan();
}

static void DYXHooked_feedCellLayout(id self, SEL _cmd) {
    if (gOrigFeedViewCellLayout) ((void (*)(id, SEL))gOrigFeedViewCellLayout)(self, _cmd);
    if ([[DYXStore shared] enabled]) {
        if ([[DYXStore shared] fullscreenPlay]) DYXApplyFullscreenToHierarchy((UIView *)self);
        if (gDYXHasAppliedModifications) DYXScheduleRiskCheck(0.15);
    }
}

static void DYXHooked_ttPlayerLayout(id self, SEL _cmd) {
    if (gOrigTTPlayerViewLayout) ((void (*)(id, SEL))gOrigTTPlayerViewLayout)(self, _cmd);
    if ([[DYXStore shared] enabled]) {
        if ([[DYXStore shared] fullscreenPlay]) DYXApplyFullscreenToHierarchy((UIView *)self);
        if (gDYXHasAppliedModifications) DYXScheduleRiskCheck(0.15);
    }
}

static void DYXSwizzle(Class cls, SEL sel, IMP newImp, IMP *outOrig) {
    if (!cls) return;
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    *outOrig = method_setImplementation(m, newImp);
}

static void DYXInstallHooks(void) {
    static BOOL done = NO;
    if (done) return;
    done = YES;

    Class winCls = objc_getClass("UIWindow");
    if (winCls) DYXSwizzle(winCls, @selector(didAddSubview:), (IMP)DYXHooked_didAddSubview, &gOrigWindowDidAddSubview);
    Class viewCls = objc_getClass("UIView");
    if (viewCls) DYXSwizzle(viewCls, @selector(didMoveToWindow), (IMP)DYXHooked_didMoveToWindow, &gOrigViewDidMoveToWindow);
    Class feedTableCls = objc_getClass("AWEFeedTableView");
    if (feedTableCls) DYXSwizzle(feedTableCls, @selector(layoutSubviews), (IMP)DYXHooked_feedTableLayout, &gOrigFeedTableViewLayout);
    Class feedCellCls = objc_getClass("AWEFeedViewCell");
    if (feedCellCls) DYXSwizzle(feedCellCls, @selector(layoutSubviews), (IMP)DYXHooked_feedCellLayout, &gOrigFeedViewCellLayout);
    Class playerCls = objc_getClass("TTPlayerView");
    if (playerCls) DYXSwizzle(playerCls, @selector(layoutSubviews), (IMP)DYXHooked_ttPlayerLayout, &gOrigTTPlayerViewLayout);
}

__attribute__((constructor))
static void DYXInit(void) {
    @autoreleasepool {
        [[NSNotificationCenter defaultCenter]
            addObserverForName:kDYXConfigChanged
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        DYXScanAllWindowsNow();
                        DYXUpdateTwoFingerGesture();
                        DYXUpdatePickGesture();
                        DYXScheduleRiskCheck(0.15);
                    }];

        DYXInstallHooks();
        DYXUpdateTwoFingerGesture();
        DYXUpdatePickGesture();

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            DYXInstallHooks();
            DYXInstallHiddenAnchor();
            DYXScanAllWindowsNow();
            DYXUpdateTwoFingerGesture();
            DYXUpdatePickGesture();
        });
    }
}
