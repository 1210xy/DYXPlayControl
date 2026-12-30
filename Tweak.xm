// Tweak.xm
// DYXPlayControl v7.0 干净重构
// 1 双指长按0.5秒呼出可拖动悬浮设置(不影响视频播放)
// 2 顶栏/底栏每项单独隐藏显示
// 3 头像/昵称/关注/点赞/评论/收藏/分享/文案/音乐及数值隐藏显示
// 4 每项可上下左右移动+缩放(含进度条/图片指示器)
// 5 拍同款/相关搜索隐藏显示与移除

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <math.h>

#pragma mark - Target Enum

typedef NS_ENUM(NSInteger, DYXTarget) {
    DYXTargetAvatar = 0,
    DYXTargetNickname,
    DYXTargetFollow,
    DYXTargetDesc,
    DYXTargetMusic,
    DYXTargetLike,
    DYXTargetComment,
    DYXTargetFavorite,
    DYXTargetShare,
    DYXTargetProgress,
    DYXTargetIndicator,
    DYXTargetPaiTongKuan,
    DYXTargetRelatedSearch,
    DYXTargetTopBar,
    DYXTargetBottomBar,
    DYXTargetBottomHome,
    DYXTargetBottomFriends,
    DYXTargetBottomPlus,
    DYXTargetBottomMessages,
    DYXTargetBottomMe,
    DYXTargetCount
};

static NSString *DYXTargetName(DYXTarget t) {
    switch (t) {
        case DYXTargetAvatar: return @"avatar";
        case DYXTargetNickname: return @"nickname";
        case DYXTargetFollow: return @"follow";
        case DYXTargetDesc: return @"desc";
        case DYXTargetMusic: return @"music";
        case DYXTargetLike: return @"like";
        case DYXTargetComment: return @"comment";
        case DYXTargetFavorite: return @"favorite";
        case DYXTargetShare: return @"share";
        case DYXTargetProgress: return @"progress";
        case DYXTargetIndicator: return @"indicator";
        case DYXTargetPaiTongKuan: return @"ptk";
        case DYXTargetRelatedSearch: return @"rs";
        case DYXTargetTopBar: return @"topbar";
        case DYXTargetBottomBar: return @"bottombar";
        case DYXTargetBottomHome: return @"b_home";
        case DYXTargetBottomFriends: return @"b_friends";
        case DYXTargetBottomPlus: return @"b_plus";
        case DYXTargetBottomMessages: return @"b_messages";
        case DYXTargetBottomMe: return @"b_me";
        default: return @"unknown";
    }
}

static NSString *DYXTargetTitle(DYXTarget t) {
    switch (t) {
        case DYXTargetAvatar: return @"头像";
        case DYXTargetNickname: return @"昵称";
        case DYXTargetFollow: return @"关注加号";
        case DYXTargetDesc: return @"文案";
        case DYXTargetMusic: return @"音乐";
        case DYXTargetLike: return @"点赞";
        case DYXTargetComment: return @"评论";
        case DYXTargetFavorite: return @"收藏";
        case DYXTargetShare: return @"分享";
        case DYXTargetProgress: return @"进度条";
        case DYXTargetIndicator: return @"图片指示器";
        case DYXTargetPaiTongKuan: return @"拍同款";
        case DYXTargetRelatedSearch: return @"相关搜索";
        case DYXTargetTopBar: return @"顶栏整体";
        case DYXTargetBottomBar: return @"底栏整体";
        case DYXTargetBottomHome: return @"底栏首页";
        case DYXTargetBottomFriends: return @"底栏朋友";
        case DYXTargetBottomPlus: return @"底栏+";
        case DYXTargetBottomMessages: return @"底栏消息";
        case DYXTargetBottomMe: return @"底栏我";
        default: return @"未知";
    }
}

static NSArray<NSNumber *> *DYXAllTargets(void) {
    return @[@(DYXTargetAvatar), @(DYXTargetNickname), @(DYXTargetFollow), @(DYXTargetDesc),
             @(DYXTargetMusic), @(DYXTargetLike), @(DYXTargetComment), @(DYXTargetFavorite),
             @(DYXTargetShare), @(DYXTargetProgress), @(DYXTargetIndicator), @(DYXTargetPaiTongKuan),
             @(DYXTargetRelatedSearch), @(DYXTargetTopBar), @(DYXTargetBottomBar),
             @(DYXTargetBottomHome), @(DYXTargetBottomFriends), @(DYXTargetBottomPlus),
             @(DYXTargetBottomMessages), @(DYXTargetBottomMe)];
}

#pragma mark - Globals & Keys

static const void *kOrigHiddenKey = &kOrigHiddenKey;
static const void *kOrigAlphaKey = &kOrigAlphaKey;
static const void *kOrigUIKey = &kOrigUIKey;
static const void *kOrigTransformKey = &kOrigTransformKey;
static const void *kSwitchKey = &kSwitchKey;
static const void *kSliderKey = &kSliderKey;
static const void *kSliderLabelKey = &kSliderLabelKey;
static const void *kTwoFingerLPKey = &kTwoFingerLPKey;

static NSMutableArray<NSString *> *gTopTitles = nil;
static BOOL gTopTitlesDirty = NO;
static BOOL gPanelVisible = NO;

#pragma mark - Helpers

static UIWindow *DYXKeyWindow(void) {
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) {
            if (w.isKeyWindow) return w;
        }
    }
    return UIApplication.sharedApplication.windows.firstObject;
}

static NSString *DYXTextOfView(UIView *v) {
    if (!v) return nil;
    if ([v isKindOfClass:[UILabel class]]) return ((UILabel *)v).text;
    if ([v isKindOfClass:[UIButton class]]) return ((UIButton *)v).titleLabel.text;
    if ([v respondsToSelector:@selector(text)]) {
        id t = nil;
        @try { t = [v valueForKey:@"text"]; } @catch (__unused NSException *e) {}
        if ([t isKindOfClass:[NSString class]]) return (NSString *)t;
        if ([t isKindOfClass:[NSAttributedString class]]) return ((NSAttributedString *)t).string;
    }
    return nil;
}

static CGFloat DYXCenterXInWindow(UIView *v) {
    UIWindow *w = DYXKeyWindow();
    if (!w) return v.center.x;
    return [v convertPoint:v.center toView:w].x;
}

static CGFloat DYXCenterYInWindow(UIView *v) {
    UIWindow *w = DYXKeyWindow();
    if (!w) return v.center.y;
    return [v convertPoint:v.center toView:w].y;
}

static BOOL DYXIsVideoRenderer(UIView *v) {
    if (!v) return YES;
    if ([v isKindOfClass:[UIWindow class]]) return YES;
    NSString *c = NSStringFromClass(v.class);
    return [c isEqualToString:@"TTPlayerView"] ||
           [c isEqualToString:@"TTMetalViewVP"] ||
           [c isEqualToString:@"AWEFeedViewCell"] ||
           [c isEqualToString:@"AWEFeedTableView"] ||
           [c isEqualToString:@"AWEAwemePlayVideoPauseIcon"];
}

static BOOL DYXContainsVideo(UIView *v) {
    if (!v || v.subviews.count == 0) return NO;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:v];
    NSInteger n = 0;
    while (stack.count > 0 && n < 100) {
        UIView *cur = stack.lastObject;
        [stack removeLastObject];
        n++;
        NSString *c = NSStringFromClass(cur.class);
        if ([c isEqualToString:@"TTPlayerView"] || [c isEqualToString:@"TTMetalViewVP"]) return YES;
        for (UIView *s in cur.subviews) [stack addObject:s];
    }
    return NO;
}

static BOOL DYXIsProtected(UIView *v) {
    if (!v) return YES;
    if ([v isKindOfClass:[UIWindow class]]) return YES;
    NSString *c = NSStringFromClass(v.class);
    if ([c isEqualToString:@"TTPlayerView"] ||
        [c isEqualToString:@"TTMetalViewVP"] ||
        [c isEqualToString:@"AWEFeedViewCell"] ||
        [c isEqualToString:@"AWEFeedTableView"] ||
        [c isEqualToString:@"AWEAwemePlayVideoPauseIcon"]) return YES;
    UIWindow *w = DYXKeyWindow();
    if (w && v.bounds.size.width >= w.bounds.size.width * 0.75 &&
        v.bounds.size.height >= w.bounds.size.height * 0.35) return YES;
    return NO;
}

static UIView *DYXFindSmallContainer(UIView *v, CGFloat maxW, CGFloat maxH) {
    if (!v) return nil;
    UIView *cur = v;
    for (int i = 0; i < 4 && cur; i++) {
        if (DYXIsVideoRenderer(cur)) return nil;
        if (cur.bounds.size.width <= maxW && cur.bounds.size.height <= maxH &&
            cur.bounds.size.width >= 12 && cur.bounds.size.height >= 12) {
            if (!DYXContainsVideo(cur)) return cur;
        }
        cur = cur.superview;
    }
    return DYXContainsVideo(v) ? nil : v;
}

#pragma mark - Apply Engine

static void DYXApplyViewState(UIView *v, BOOL hide, BOOL remove, NSString *targetName) {
    if (!v || DYXIsProtected(v) || DYXContainsVideo(v)) return;

    if (!objc_getAssociatedObject(v, kOrigHiddenKey)) {
        objc_setAssociatedObject(v, kOrigHiddenKey, @(v.hidden), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(v, kOrigAlphaKey, @(v.alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(v, kOrigUIKey, @(v.userInteractionEnabled), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(v, kOrigTransformKey, [NSValue valueWithCGAffineTransform:v.transform], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    NSNumber *oh = objc_getAssociatedObject(v, kOrigHiddenKey);
    NSNumber *oa = objc_getAssociatedObject(v, kOrigAlphaKey);
    NSNumber *oui = objc_getAssociatedObject(v, kOrigUIKey);
    NSValue *ot = objc_getAssociatedObject(v, kOrigTransformKey);

    BOOL origHidden = oh ? oh.boolValue : NO;
    CGFloat origAlpha = oa ? oa.doubleValue : 1.0;
    BOOL origUI = oui ? oui.boolValue : YES;
    CGAffineTransform origT = ot ? ot.CGAffineTransformValue : CGAffineTransformIdentity;

    BOOL newHidden = hide || remove;
    CGFloat newAlpha = origAlpha;
    BOOL newUI = origUI;
    CGAffineTransform newT = origT;

    if (remove) {
        newAlpha = 0.0;
        newUI = NO;
        newT = CGAffineTransformMakeScale(0.001, 0.001);
    } else if (!hide && targetName.length > 0) {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        NSString *base = [@"dyx_t_" stringByAppendingString:targetName];
        CGFloat l = [ud doubleForKey:[base stringByAppendingString:@"_l"]];
        CGFloat r = [ud doubleForKey:[base stringByAppendingString:@"_r"]];
        CGFloat u = [ud doubleForKey:[base stringByAppendingString:@"_u"]];
        CGFloat d = [ud doubleForKey:[base stringByAppendingString:@"_d"]];
        id sobj = [ud objectForKey:[base stringByAppendingString:@"_s"]];
        CGFloat s = sobj ? [sobj doubleValue] : 1.0;
        CGFloat tx = r - l;
        CGFloat ty = d - u;
        if (fabs(tx) > 0.01 || fabs(ty) > 0.01 || fabs(s - 1.0) > 0.01) {
            CGAffineTransform tr = CGAffineTransformMakeTranslation(tx, ty);
            tr = CGAffineTransformScale(tr, s, s);
            newT = CGAffineTransformIsIdentity(origT) ? tr : CGAffineTransformConcat(tr, origT);
        }
    }

    if (v.hidden == newHidden &&
        fabs(v.alpha - newAlpha) < 0.001 &&
        v.userInteractionEnabled == newUI &&
        CGAffineTransformEqualToTransform(v.transform, newT)) {
        return;
    }

    v.hidden = newHidden;
    v.alpha = newAlpha;
    v.userInteractionEnabled = newUI;
    v.transform = newT;
}

#pragma mark - Top Bar

static NSString *DYXExtractTitle(UIView *item) {
    if (!item) return nil;
    NSMutableArray *stack = [NSMutableArray arrayWithObject:item];
    NSInteger visited = 0;
    while (stack.count > 0 && visited < 40) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        visited++;
        NSString *t = DYXTextOfView(v);
        if (t.length > 0) {
            NSString *trim = [t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (trim.length > 0 && trim.length <= 10) return trim;
        }
        for (UIView *s in v.subviews) [stack addObject:s];
    }
    return nil;
}

static void DYXUpdateTopTitles(NSArray<NSString *> *titles) {
    static NSArray<NSString *> *last = nil;
    if (last && [last isEqualToArray:titles]) return;
    last = [titles copy];
    gTopTitles = [titles mutableCopy];
    gTopTitlesDirty = YES;
    if (gPanelVisible) {
        dispatch_async(dispatch_get_main_queue(), ^{
            DYXSettingsPanel *p = [DYXSettingsPanel shared];
            if (!p.hidden && [p currentTab] == 0) [p reloadContent];
            gTopTitlesDirty = NO;
        });
    }
}

static void DYXHandleTopBar(UIView *root, NSUserDefaults *ud) {
    BOOL hideAll = [ud boolForKey:@"dyx_hide_top_all"];
    DYXApplyViewState(root, hideAll, NO, @"topbar");

    // collect top tab items
    NSMutableArray *items = [NSMutableArray array];
    NSMutableArray *q = [NSMutableArray arrayWithObject:root];
    while (q.count > 0) {
        UIView *cur = q.lastObject;
        [q removeLastObject];
        if ([NSStringFromClass(cur.class) isEqualToString:@"AWEHPTabItemView"]) {
            [items addObject:cur];
            continue;
        }
        for (UIView *s in cur.subviews) [q addObject:s];
    }
    NSArray *sortedItems = [items sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat xa = DYXCenterXInWindow(a), xb = DYXCenterXInWindow(b);
        if (xa < xb) return NSOrderedAscending;
        if (xa > xb) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    NSMutableArray *titles = [NSMutableArray array];
    for (NSInteger i = 0; i < (NSInteger)sortedItems.count; i++) {
        UIView *item = sortedItems[i];
        NSString *title = DYXExtractTitle(item);
        if (title.length == 0) title = [NSString stringWithFormat:@"频道%ld", (long)(i + 1)];
        if (![titles containsObject:title]) [titles addObject:title];
        NSString *key = [NSString stringWithFormat:@"dyx_top_item_%@", title];
        BOOL hide = hideAll || [ud boolForKey:key];
        DYXApplyViewState(item, hide, NO, nil);
    }

    // menu / search
    NSMutableArray *q2 = [NSMutableArray arrayWithObject:root];
    while (q2.count > 0) {
        UIView *cur = q2.lastObject;
        [q2 removeLastObject];
        NSString *c = NSStringFromClass(cur.class);
        NSString *extra = nil;
        if ([c containsString:@"LeftSideBarEntrance"] || [c containsString:@"TopBarMenu"]) extra = @"菜单";
        else if ([c containsString:@"SearchBubbleEntrance"] || [c containsString:@"SearchButton"]) extra = @"搜索";
        if (extra) {
            if (![titles containsObject:extra]) [titles addObject:extra];
            NSString *key = [NSString stringWithFormat:@"dyx_top_item_%@", extra];
            DYXApplyViewState(cur, hideAll || [ud boolForKey:key], NO, nil);
        }
        for (UIView *s in cur.subviews) [q2 addObject:s];
    }

    if (titles.count > 0) DYXUpdateTopTitles(titles);
}

#pragma mark - Bottom Bar

static void DYXHandleBottomBar(UIView *bar, NSUserDefaults *ud) {
    BOOL hideAll = [ud boolForKey:@"dyx_hide_bottom_all"];
    DYXApplyViewState(bar, hideAll, NO, @"bottombar");
    if (hideAll) return;

    NSMutableArray *cands = [NSMutableArray array];
    NSMutableArray *q = [NSMutableArray arrayWithObject:bar];
    while (q.count > 0) {
        UIView *cur = q.lastObject;
        [q removeLastObject];
        NSString *c = NSStringFromClass(cur.class);
        if ([c containsString:@"AWENormalModeTabBarGeneralButton"] ||
            [c containsString:@"AWENormalModeTabBarGeneralPlusInnerButton"]) {
            if (cur.bounds.size.width >= 16 && cur.bounds.size.height >= 16) [cands addObject:cur];
        }
        for (UIView *s in cur.subviews) [q addObject:s];
    }

    NSMutableArray *filtered = [NSMutableArray array];
    for (UIView *v in cands) {
        BOOL contained = NO;
        for (UIView *o in cands) {
            if (o != v && [v isDescendantOfView:o]) { contained = YES; break; }
        }
        if (!contained) [filtered addObject:v];
    }

    NSArray *sorted = [filtered sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat xa = DYXCenterXInWindow(a), xb = DYXCenterXInWindow(b);
        if (xa < xb) return NSOrderedAscending;
        if (xa > xb) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    NSArray *keys = @[@"dyx_bottom_home", @"dyx_bottom_friends", @"dyx_bottom_plus", @"dyx_bottom_messages", @"dyx_bottom_me"];
    NSArray *targets = @[@"b_home", @"b_friends", @"b_plus", @"b_messages", @"b_me"];

    for (NSInteger i = 0; i < (NSInteger)sorted.count && i < 5; i++) {
        UIView *slot = sorted[i];
        NSString *txt = nil;
        NSMutableArray *q2 = [NSMutableArray arrayWithObject:slot];
        while (q2.count > 0 && !txt) {
            UIView *x = q2.lastObject;
            [q2 removeLastObject];
            NSString *t = DYXTextOfView(x);
            if (t.length > 0) { txt = t; break; }
            for (UIView *s in x.subviews) [q2 addObject:s];
        }
        NSInteger idx = i;
        if (txt) {
            if ([txt containsString:@"首页"]) idx = 0;
            else if ([txt containsString:@"朋友"]) idx = 1;
            else if ([txt containsString:@"消息"]) idx = 3;
            else if ([txt containsString:@"我"]) idx = 4;
            else if ([txt containsString:@"+"]) idx = 2;
        } else if ([NSStringFromClass(slot.class) containsString:@"Plus"]) {
            idx = 2;
        }
        if (idx >= 0 && idx < 5) {
            DYXApplyViewState(slot, [ud boolForKey:keys[idx]], NO, targets[idx]);
        }
    }
}

#pragma mark - Profile / Interaction / Other Elements

static void DYXHandleProfileContainer(UIView *container, NSUserDefaults *ud) {
    NSMutableArray *stack = [NSMutableArray arrayWithObject:container];
    UIView *nickView = nil;
    UIView *followView = nil;
    NSInteger visited = 0;

    while (stack.count > 0 && visited < 100) {
        UIView *cur = stack.lastObject;
        [stack removeLastObject];
        visited++;
        if (cur != container) {
            NSString *txt = DYXTextOfView(cur);
            NSString *c = NSStringFromClass(cur.class);
            if (txt.length > 0) {
                if ([txt containsString:@"关注"] && ![txt containsString:@"你的"]) {
                    if (!followView) followView = cur;
                } else if ([txt isEqualToString:@"+"] || [txt isEqualToString:@"＋"]) {
                    if (!followView) followView = cur;
                } else if (!nickView && txt.length >= 2 &&
                           ![txt containsString:@"抖音号"] &&
                           ![txt containsString:@"IP"] &&
                           ![txt containsString:@"·"] &&
                           ![txt containsString:@"直播中"]) {
                    if ([cur isKindOfClass:[UILabel class]] || [cur isKindOfClass:[UIButton class]] || [c containsString:@"Label"]) {
                        nickView = cur;
                    } else if (!nickView) {
                        nickView = cur;
                    }
                }
            } else {
                if (!followView && ([c containsString:@"Follow"] || [c containsString:@"Plus"])) {
                    if (cur.bounds.size.width <= 80 && cur.bounds.size.height <= 80) followView = cur;
                }
            }
        }
        for (UIView *sub in cur.subviews) [stack addObject:sub];
    }

    if (nickView) DYXApplyViewState(nickView, [ud boolForKey:@"dyx_hide_nickname"], NO, @"nickname");
    if (followView) DYXApplyViewState(followView, [ud boolForKey:@"dyx_hide_follow"], NO, @"follow");
}

static void DYXHandleElementStack(UIView *stackView, NSUserDefaults *ud) {
    NSMutableArray *btns = [NSMutableArray array];
    NSMutableArray *q = [NSMutableArray arrayWithObject:stackView];
    while (q.count > 0) {
        UIView *cur = q.lastObject;
        [q removeLastObject];
        if ([NSStringFromClass(cur.class) isEqualToString:@"AWEBaseElementView"]) [btns addObject:cur];
        for (UIView *s in cur.subviews) [q addObject:s];
    }
    if (btns.count == 0) return;

    NSArray *sorted = [btns sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat ya = DYXCenterYInWindow(a), yb = DYXCenterYInWindow(b);
        if (ya < yb) return NSOrderedAscending;
        if (ya > yb) return NSOrderedDescending;
        return NSOrderedSame;
    }];

    for (NSInteger i = 0; i < (NSInteger)sorted.count && i < 4; i++) {
        UIView *btn = sorted[i];
        NSString *txt = nil;
        NSMutableArray *q2 = [NSMutableArray arrayWithObject:btn];
        while (q2.count > 0 && !txt) {
            UIView *x = q2.lastObject;
            [q2 removeLastObject];
            NSString *t = DYXTextOfView(x);
            if (t.length > 0) { txt = t; break; }
            for (UIView *s in x.subviews) [q2 addObject:s];
        }
        NSString *c = NSStringFromClass(btn.class);
        NSInteger kind = i;
        if (txt) {
            if ([txt containsString:@"收藏"] || [c containsString:@"Favorite"]) kind = 2;
            else if ([txt containsString:@"分享"] || [c containsString:@"Share"]) kind = 3;
            else if ([txt containsString:@"评论"] || [c containsString:@"Comment"]) kind = 1;
            else if ([txt containsString:@"赞"] || [c containsString:@"Digg"] || [c containsString:@"Like"]) kind = 0;
        } else {
            if ([c containsString:@"Favorite"]) kind = 2;
            else if ([c containsString:@"Share"]) kind = 3;
            else if ([c containsString:@"Comment"]) kind = 1;
            else if ([c containsString:@"Digg"] || [c containsString:@"Like"]) kind = 0;
        }

        if (kind == 0) DYXApplyViewState(btn, [ud boolForKey:@"dyx_hide_like"], NO, @"like");
        else if (kind == 1) DYXApplyViewState(btn, [ud boolForKey:@"dyx_hide_comment"], NO, @"comment");
        else if (kind == 2) DYXApplyViewState(btn, [ud boolForKey:@"dyx_hide_favorite"], NO, @"favorite");
        else if (kind == 3) DYXApplyViewState(btn, [ud boolForKey:@"dyx_hide_share"], NO, @"share");
    }
}

#pragma mark - Recursive Scan

static void DYXScanViewRecursive(UIView *v, NSMutableSet *visited, NSUserDefaults *ud) {
    if (!v) return;
    NSNumber *addr = @((uintptr_t)v);
    if ([visited containsObject:addr]) return;
    [visited addObject:addr];

    NSString *cls = NSStringFromClass(v.class);
    if (cls.length == 0) return;
    if ([cls hasPrefix:@"DYX"]) return;
    if ([cls isEqualToString:@"TTPlayerView"] || [cls isEqualToString:@"TTMetalViewVP"]) return;

    if ([cls isEqualToString:@"AWEPlayInteractionUserProfilePictureView"]) {
        DYXApplyViewState(v, [ud boolForKey:@"dyx_hide_avatar"], NO, @"avatar");
    } else if ([cls isEqualToString:@"AWEPlayInteractionUserProfileContainerView"]) {
        DYXHandleProfileContainer(v, ud);
    } else if ([cls isEqualToString:@"AWEPlayInteractionDescriptionLabel"]) {
        DYXApplyViewState(v, [ud boolForKey:@"dyx_hide_desc"], NO, @"desc");
    } else if ([cls isEqualToString:@"AWEPlayInteractionSingleSongMusicStyleView"] ||
               [cls isEqualToString:@"AWEMusicCoverButton"]) {
        DYXApplyViewState(v, [ud boolForKey:@"dyx_hide_music"], NO, @"music");
    } else if ([cls isEqualToString:@"AWEElementStackView"]) {
        DYXHandleElementStack(v, ud);
    } else if ([cls isEqualToString:@"AWEFeedTopBarContainer"]) {
        DYXHandleTopBar(v, ud);
    } else if ([cls isEqualToString:@"AWENormalModeTabBar"]) {
        DYXHandleBottomBar(v, ud);
    } else if ([cls isEqualToString:@"AWEFeedVideoButton"] ||
               [cls isEqualToString:@"AWEFeedVideoButtonContainerView"]) {
        BOOL hide = [ud boolForKey:@"dyx_hide_ptk"];
        BOOL rem = [ud boolForKey:@"dyx_remove_ptk"];
        DYXApplyViewState(v, hide, rem, @"ptk");
    } else if ([cls containsString:@"RelatedSearch"] || [cls containsString:@"SearchRecommend"]) {
        BOOL hide = [ud boolForKey:@"dyx_hide_rs"];
        BOOL rem = [ud boolForKey:@"dyx_remove_rs"];
        DYXApplyViewState(v, hide, rem, @"rs");
    }

    if (([cls containsString:@"Progress"] || [cls containsString:@"Seek"] || [cls containsString:@"Slider"]) &&
        ![cls containsString:@"Publish"] &&
        ![cls containsString:@"ScrollIndicator"] &&
        ![cls containsString:@"Refresh"] &&
        ![cls containsString:@"Loading"] &&
        v.bounds.size.width >= 40 && v.bounds.size.height <= 60 && v.bounds.size.height > 1) {
        DYXApplyViewState(v, [ud boolForKey:@"dyx_hide_progress"], NO, @"progress");
    }

    if (([v isKindOfClass:[UIPageControl class]] ||
         ([cls containsString:@"Indicator"] || [cls containsString:@"PageControl"] || [cls containsString:@"SlideDot"])) &&
        ![cls containsString:@"ScrollIndicator"] &&
        ![cls containsString:@"Loading"] &&
        v.bounds.size.width <= 260 && v.bounds.size.height <= 60) {
        DYXApplyViewState(v, [ud boolForKey:@"dyx_hide_indicator"], NO, @"indicator");
    }

    NSString *txt = DYXTextOfView(v);
    if (txt.length > 0) {
        if ([txt isEqualToString:@"拍同款"]) {
            UIView *c = DYXFindSmallContainer(v, 180, 180);
            if (c) DYXApplyViewState(c, [ud boolForKey:@"dyx_hide_ptk"], [ud boolForKey:@"dyx_remove_ptk"], @"ptk");
        } else if ([txt containsString:@"相关搜索"] || [txt containsString:@"大家都在搜"] || [txt containsString:@"猜你想搜"]) {
            UIView *c = DYXFindSmallContainer(v, 460, 160);
            if (c) DYXApplyViewState(c, [ud boolForKey:@"dyx_hide_rs"], [ud boolForKey:@"dyx_remove_rs"], @"rs");
        } else if ([txt isEqualToString:@"全屏观看"]) {
            UIView *c = DYXFindSmallContainer(v, 220, 90);
            if (c) DYXApplyViewState(c, [ud boolForKey:@"dyx_hide_fullscreen"], NO, nil);
        }
    }

    for (UIView *sub in v.subviews) {
        DYXScanViewRecursive(sub, visited, ud);
    }
}

static void DYXScanAllNow(void) {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ DYXScanAllNow(); });
        return;
    }
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSMutableSet *visited = [NSMutableSet set];
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        if ([NSStringFromClass(w.class) hasPrefix:@"DYX"]) continue;
        DYXScanViewRecursive(w, visited, ud);
    }
}

static void DYXScheduleScan(void) {
    static BOOL pending = NO;
    if (pending) return;
    pending = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        pending = NO;
        DYXScanAllNow();
    });
}

#pragma mark - Settings Panel

@class DYXSettingsPanel;
static DYXSettingsPanel *gPanelInstance = nil;

@interface DYXSettingsPanel : UIView {
    UIScrollView *_tabScroll;
    NSMutableArray<UIButton *> *_tabBtns;
    UIScrollView *_contentScroll;
    NSInteger _tab;
    DYXTarget _currentTarget;
    NSMutableArray<UIButton *> *_targetBtns;
    UISlider *_sL, *_sR, *_sU, *_sD, *_sS;
    UILabel *_lL, *_lR, *_lU, *_lD, *_lS;
    CGPoint _lastCenter;
}
+ (instancetype)shared;
- (NSInteger)currentTab;
- (void)toggle;
- (void)reloadContent;
- (void)updateSlidersForTarget;
@end

static NSString *DYXKeyForTarget(DYXTarget t, NSString *suffix) {
    return [NSString stringWithFormat:@"dyx_t_%@_%@", DYXTargetName(t), suffix];
}

@implementation DYXSettingsPanel

+ (instancetype)shared {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        gPanelInstance = [[DYXSettingsPanel alloc] initWithFrame:CGRectMake(10, 90, 330, 500)];
        gPanelInstance.hidden = YES;
    });
    return gPanelInstance;
}

- (NSInteger)currentTab { return _tab; }

- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        self.backgroundColor = [UIColor colorWithWhite:0.12 alpha:0.94];
        self.layer.cornerRadius = 18;
        self.layer.borderWidth = 1;
        self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.25].CGColor;
        self.clipsToBounds = YES;
        _tab = 0;
        _currentTarget = DYXTargetAvatar;
        _tabBtns = [NSMutableArray array];
        _targetBtns = [NSMutableArray array];
        [self setupUI];
    }
    return self;
}

- (void)setupUI {
    CGFloat w = self.bounds.size.width;

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 40)];
    header.backgroundColor = [UIColor colorWithWhite:0.22 alpha:0.95];
    [self addSubview:header];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(12, 8, w - 70, 24)];
    title.text = @"DYX 设置（双指长按0.5秒）";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont boldSystemFontOfSize:14];
    [header addSubview:title];

    UIButton *hideBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    hideBtn.frame = CGRectMake(w - 58, 6, 50, 28);
    hideBtn.backgroundColor = [UIColor colorWithWhite:1 alpha:0.18];
    hideBtn.layer.cornerRadius = 12;
    [hideBtn setTitle:@"收起" forState:UIControlStateNormal];
    [hideBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    hideBtn.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [hideBtn addTarget:self action:@selector(hideSelf) forControlEvents:UIControlEventTouchUpInside];
    [header addSubview:hideBtn];

    [header addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)]];

    _tabScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 44, w, 34)];
    _tabScroll.showsHorizontalScrollIndicator = NO;
    [self addSubview:_tabScroll];

    NSArray *titles = @[@"顶栏", @"底栏", @"元素", @"移动缩放", @"拍同款/搜索"];
    CGFloat tx = 8;
    for (NSInteger i = 0; i < (NSInteger)titles.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        CGFloat bw = [titles[i] length] * 14 + 18;
        b.frame = CGRectMake(tx, 3, bw, 28);
        b.layer.cornerRadius = 14;
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        b.tag = i;
        [b addTarget:self action:@selector(tabTap:) forControlEvents:UIControlEventTouchUpInside];
        [_tabScroll addSubview:b];
        [_tabBtns addObject:b];
        tx += bw + 6;
    }
    _tabScroll.contentSize = CGSizeMake(tx, 34);

    _contentScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 80, w, self.bounds.size.height - 80)];
    _contentScroll.showsVerticalScrollIndicator = YES;
    [self addSubview:_contentScroll];

    [self updateTabStyles];
    [self reloadContent];
}

- (void)updateTabStyles {
    for (UIButton *b in _tabBtns) {
        BOOL sel = (b.tag == _tab);
        b.backgroundColor = sel ? [UIColor whiteColor] : [UIColor colorWithWhite:1 alpha:0.14];
        [b setTitleColor:(sel ? [UIColor blackColor] : [UIColor whiteColor]) forState:UIControlStateNormal];
    }
}

- (void)tabTap:(UIButton *)b {
    _tab = b.tag;
    [self updateTabStyles];
    [self reloadContent];
}

- (void)hideSelf {
    self.hidden = YES;
    gPanelVisible = NO;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) _lastCenter = self.center;
    CGPoint tr = [pan translationInView:self.superview];
    self.center = CGPointMake(_lastCenter.x + tr.x, _lastCenter.y + tr.y);
}

- (void)showOnWindow {
    UIWindow *win = DYXKeyWindow();
    if (!win) return;
    if (self.superview != win) [win addSubview:self];
    self.hidden = NO;
    [win bringSubviewToFront:self];
    gPanelVisible = YES;
    [self reloadContent];
}

- (void)toggle {
    if (self.hidden || !self.superview) [self showOnWindow];
    else [self hideSelf];
}

#pragma mark UI Rows

- (UISwitch *)addSwitchRow:(NSString *)title key:(NSString *)key y:(CGFloat *)y {
    CGFloat w = _contentScroll.bounds.size.width;
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(8, *y, w - 16, 38)];
    row.backgroundColor = [UIColor colorWithWhite:1 alpha:0.07];
    row.layer.cornerRadius = 10;
    [_contentScroll addSubview:row];

    UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(10, 0, row.bounds.size.width - 70, 38)];
    lab.text = title;
    lab.textColor = [UIColor whiteColor];
    lab.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    [row addSubview:lab];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(row.bounds.size.width - 54, 5, 50, 28)];
    sw.transform = CGAffineTransformMakeScale(0.8, 0.8);
    sw.on = [[NSUserDefaults standardUserDefaults] boolForKey:key];
    objc_setAssociatedObject(sw, kSwitchKey, key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:sw];

    *y += 44;
    return sw;
}

- (void)switchChanged:(UISwitch *)sw {
    NSString *key = objc_getAssociatedObject(sw, kSwitchKey);
    if (!key) return;
    [[NSUserDefaults standardUserDefaults] setBool:sw.on forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
    DYXScheduleScan();
}

- (UISlider *)addSliderRow:(NSString *)title key:(NSString *)key min:(CGFloat)mn max:(CGFloat)mx isScale:(BOOL)isScale y:(CGFloat *)y labelOut:(UILabel **)outLabel {
    CGFloat w = _contentScroll.bounds.size.width;
    UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(14, *y, 150, 18)];
    lab.text = title;
    lab.textColor = [UIColor colorWithWhite:1 alpha:0.9];
    lab.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [_contentScroll addSubview:lab];

    UILabel *val = [[UILabel alloc] initWithFrame:CGRectMake(w - 82, *y, 68, 18)];
    val.textAlignment = NSTextAlignmentRight;
    val.textColor = [UIColor whiteColor];
    val.font = [UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
    [_contentScroll addSubview:val];

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(12, *y + 18, w - 24, 24)];
    sl.minimumValue = mn;
    sl.maximumValue = mx;
    id obj = [[NSUserDefaults standardUserDefaults] objectForKey:key];
    sl.value = obj ? [obj doubleValue] : (isScale ? 1.0 : 0.0);
    objc_setAssociatedObject(sl, kSliderKey, key, OBJC_ASSOCIATION_COPY_NONATOMIC);
    objc_setAssociatedObject(sl, kSliderLabelKey, val, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [sl addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [_contentScroll addSubview:sl];

    val.text = isScale ? [NSString stringWithFormat:@"%.2fx", sl.value] : [NSString stringWithFormat:@"%.0f pt", sl.value];
    if (outLabel) *outLabel = val;
    *y += 52;
    return sl;
}

- (void)sliderChanged:(UISlider *)sl {
    NSString *key = objc_getAssociatedObject(sl, kSliderKey);
    if (!key) return;
    [[NSUserDefaults standardUserDefaults] setDouble:sl.value forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
    UILabel *val = objc_getAssociatedObject(sl, kSliderLabelKey);
    BOOL isScale = [key hasSuffix:@"_s"];
    if (val) val.text = isScale ? [NSString stringWithFormat:@"%.2fx", sl.value] : [NSString stringWithFormat:@"%.0f pt", sl.value];
    DYXScheduleScan();
}

- (void)reloadContent {
    for (UIView *v in _contentScroll.subviews) [v removeFromSuperview];
    [_targetBtns removeAllObjects];
    _sL = _sR = _sU = _sD = _sS = nil;
    _lL = _lR = _lU = _lD = _lS = nil;
    CGFloat y = 8;

    if (_tab == 0) {
        [self addSwitchRow:@"隐藏整个顶栏" key:@"dyx_hide_top_all" y:&y];
        NSArray *titles = gTopTitles.count ? [gTopTitles copy] : @[@"热点", @"经验", @"团购", @"直播", @"关注", @"商城", @"推荐"];
        for (NSString *t in titles) {
            NSString *key = [NSString stringWithFormat:@"dyx_top_item_%@", t];
            [self addSwitchRow:[NSString stringWithFormat:@"隐藏「%@」", t] key:key y:&y];
        }
    } else if (_tab == 1) {
        [self addSwitchRow:@"隐藏整个底栏" key:@"dyx_hide_bottom_all" y:&y];
        NSArray *names = @[@"首页", @"朋友", @"+", @"消息", @"我"];
        NSArray *keys = @[@"dyx_bottom_home", @"dyx_bottom_friends", @"dyx_bottom_plus", @"dyx_bottom_messages", @"dyx_bottom_me"];
        for (NSInteger i = 0; i < 5; i++) {
            [self addSwitchRow:[NSString stringWithFormat:@"隐藏底栏「%@」", names[i]] key:keys[i] y:&y];
        }
    } else if (_tab == 2) {
        NSArray *rows = @[
            @[@"隐藏头像", @"dyx_hide_avatar"],
            @[@"隐藏昵称", @"dyx_hide_nickname"],
            @[@"隐藏关注加号", @"dyx_hide_follow"],
            @[@"隐藏文案", @"dyx_hide_desc"],
            @[@"隐藏音乐/旋转音频", @"dyx_hide_music"],
            @[@"隐藏点赞(含数值)", @"dyx_hide_like"],
            @[@"隐藏评论(含数值)", @"dyx_hide_comment"],
            @[@"隐藏收藏(含数值)", @"dyx_hide_favorite"],
            @[@"隐藏分享(含数值)", @"dyx_hide_share"],
            @[@"隐藏进度条", @"dyx_hide_progress"],
            @[@"隐藏图片指示器", @"dyx_hide_indicator"],
            @[@"隐藏全屏观看", @"dyx_hide_fullscreen"]
        ];
        for (NSArray *pair in rows) {
            [self addSwitchRow:pair[0] key:pair[1] y:&y];
        }
    } else if (_tab == 3) {
        CGFloat w = _contentScroll.bounds.size.width;
        UIScrollView *ts = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 0, w, 36)];
        ts.showsHorizontalScrollIndicator = NO;
        [_contentScroll addSubview:ts];
        CGFloat tx = 8;
        NSArray *all = DYXAllTargets();
        for (NSNumber *num in all) {
            DYXTarget t = (DYXTarget)num.integerValue;
            NSString *title = DYXTargetTitle(t);
            UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
            CGFloat bw = [title length] * 13 + 16;
            b.frame = CGRectMake(tx, 4, bw, 28);
            b.layer.cornerRadius = 14;
            [b setTitle:title forState:UIControlStateNormal];
            b.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
            b.tag = t;
            [b addTarget:self action:@selector(targetTap:) forControlEvents:UIControlEventTouchUpInside];
            [ts addSubview:b];
            [_targetBtns addObject:b];
            tx += bw + 6;
        }
        ts.contentSize = CGSizeMake(tx, 36);
        y = 42;

        NSString *base = [@"dyx_t_" stringByAppendingString:DYXTargetName(_currentTarget)];
        _sL = [self addSliderRow:@"左移" key:[base stringByAppendingString:@"_l"] min:0 max:1000 isScale:NO y:&y labelOut:&_lL];
        _sR = [self addSliderRow:@"右移" key:[base stringByAppendingString:@"_r"] min:0 max:1000 isScale:NO y:&y labelOut:&_lR];
        _sU = [self addSliderRow:@"上移" key:[base stringByAppendingString:@"_u"] min:0 max:1000 isScale:NO y:&y labelOut:&_lU];
        _sD = [self addSliderRow:@"下移" key:[base stringByAppendingString:@"_d"] min:0 max:1000 isScale:NO y:&y labelOut:&_lD];
        _sS = [self addSliderRow:@"缩放" key:[base stringByAppendingString:@"_s"] min:0.2 max:3.0 isScale:YES y:&y labelOut:&_lS];

        UIButton *resetCur = [UIButton buttonWithType:UIButtonTypeSystem];
        resetCur.frame = CGRectMake(12, y, 100, 30);
        resetCur.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
        resetCur.layer.cornerRadius = 10;
        [resetCur setTitle:@"重置当前" forState:UIControlStateNormal];
        [resetCur setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        resetCur.titleLabel.font = [UIFont systemFontOfSize:12];
        [resetCur addTarget:self action:@selector(resetCurrentTarget) forControlEvents:UIControlEventTouchUpInside];
        [_contentScroll addSubview:resetCur];

        UIButton *resetAll = [UIButton buttonWithType:UIButtonTypeSystem];
        resetAll.frame = CGRectMake(120, y, 100, 30);
        resetAll.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
        resetAll.layer.cornerRadius = 10;
        [resetAll setTitle:@"重置全部" forState:UIControlStateNormal];
        [resetAll setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        resetAll.titleLabel.font = [UIFont systemFontOfSize:12];
        [resetAll addTarget:self action:@selector(resetAllConfig) forControlEvents:UIControlEventTouchUpInside];
        [_contentScroll addSubview:resetAll];
        y += 38;

        [self updateTargetButtonStyles];
        [self updateSlidersForTarget];
    } else {
        [self addSwitchRow:@"隐藏拍同款" key:@"dyx_hide_ptk" y:&y];
        [self addSwitchRow:@"彻底移除拍同款" key:@"dyx_remove_ptk" y:&y];
        [self addSwitchRow:@"隐藏相关搜索" key:@"dyx_hide_rs" y:&y];
        [self addSwitchRow:@"彻底移除相关搜索" key:@"dyx_remove_rs" y:&y];
        UILabel *tip = [[UILabel alloc] initWithFrame:CGRectMake(14, y + 4, _contentScroll.bounds.size.width - 28, 40)];
        tip.text = @"隐藏=不可见仍占布局；彻底移除=折叠并禁止交互，可随时恢复。";
        tip.numberOfLines = 0;
        tip.textColor = [UIColor colorWithWhite:1 alpha:0.65];
        tip.font = [UIFont systemFontOfSize:11];
        [_contentScroll addSubview:tip];
        y += 48;
    }

    _contentScroll.contentSize = CGSizeMake(_contentScroll.bounds.size.width, y + 20);
}

- (void)targetTap:(UIButton *)b {
    _currentTarget = (DYXTarget)b.tag;
    [self updateTargetButtonStyles];
    [self updateSlidersForTarget];
}

- (void)updateTargetButtonStyles {
    for (UIButton *btn in _targetBtns) {
        BOOL sel = (btn.tag == _currentTarget);
        btn.backgroundColor = sel ? [UIColor whiteColor] : [UIColor colorWithWhite:1 alpha:0.16];
        [btn setTitleColor:(sel ? [UIColor blackColor] : [UIColor whiteColor]) forState:UIControlStateNormal];
    }
}

- (void)updateSlidersForTarget {
    if (!_sL) return;
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *base = [@"dyx_t_" stringByAppendingString:DYXTargetName(_currentTarget)];
    _sL.value = [ud doubleForKey:[base stringByAppendingString:@"_l"]];
    _sR.value = [ud doubleForKey:[base stringByAppendingString:@"_r"]];
    _sU.value = [ud doubleForKey:[base stringByAppendingString:@"_u"]];
    _sD.value = [ud doubleForKey:[base stringByAppendingString:@"_d"]];
    id sobj = [ud objectForKey:[base stringByAppendingString:@"_s"]];
    _sS.value = sobj ? [sobj doubleValue] : 1.0;
    _lL.text = [NSString stringWithFormat:@"%.0f pt", _sL.value];
    _lR.text = [NSString stringWithFormat:@"%.0f pt", _sR.value];
    _lU.text = [NSString stringWithFormat:@"%.0f pt", _sU.value];
    _lD.text = [NSString stringWithFormat:@"%.0f pt", _sD.value];
    _lS.text = [NSString stringWithFormat:@"%.2fx", _sS.value];
}

- (void)resetCurrentTarget {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *base = [@"dyx_t_" stringByAppendingString:DYXTargetName(_currentTarget)];
    [ud removeObjectForKey:[base stringByAppendingString:@"_l"]];
    [ud removeObjectForKey:[base stringByAppendingString:@"_r"]];
    [ud removeObjectForKey:[base stringByAppendingString:@"_u"]];
    [ud removeObjectForKey:[base stringByAppendingString:@"_d"]];
    [ud removeObjectForKey:[base stringByAppendingString:@"_s"]];
    [ud synchronize];
    [self updateSlidersForTarget];
    DYXScheduleScan();
}

- (void)resetAllConfig {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSDictionary *dict = [ud dictionaryRepresentation];
    for (NSString *k in dict.allKeys) {
        if ([k hasPrefix:@"dyx_"]) [ud removeObjectForKey:k];
    }
    [ud synchronize];
    [self reloadContent];
    DYXScheduleScan();
}
@end

#pragma mark - Gesture

@interface DYXGestureProxy : NSObject <UIGestureRecognizerDelegate>
+ (instancetype)shared;
- (void)handleTwoFinger:(UILongPressGestureRecognizer *)lp;
@end

@implementation DYXGestureProxy
+ (instancetype)shared {
    static DYXGestureProxy *g;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ g = [DYXGestureProxy new]; });
    return g;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)o {
    return YES;
}
- (void)handleTwoFinger:(UILongPressGestureRecognizer *)lp {
    if (lp.state == UIGestureRecognizerStateBegan) {
        [[DYXSettingsPanel shared] toggle];
    }
}
@end

static void DYXAttachTwoFinger(UIWindow *w) {
    if (!w) return;
    UILongPressGestureRecognizer *lp = objc_getAssociatedObject(w, kTwoFingerLPKey);
    if (!lp) {
        lp = [[UILongPressGestureRecognizer alloc] initWithTarget:[DYXGestureProxy shared] action:@selector(handleTwoFinger:)];
        lp.numberOfTouchesRequired = 2;
        lp.minimumPressDuration = 0.5;
        lp.cancelsTouchesInView = NO;
        lp.delegate = [DYXGestureProxy shared];
        [w addGestureRecognizer:lp];
        objc_setAssociatedObject(w, kTwoFingerLPKey, lp, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    lp.enabled = YES;
}

#pragma mark - Swizzles

static void DYXSwizzle(Class cls, SEL sel, IMP newImp, IMP *outOrig) {
    if (!cls) return;
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    *outOrig = method_setImplementation(m, newImp);
}

static IMP gOrigWinAdd = NULL;
static IMP gOrigViewDidMove = NULL;
static IMP gOrigCellLayout = NULL;
static IMP gOrigTableLayout = NULL;
static IMP gOrigTopLayout = NULL;
static IMP gOrigBottomLayout = NULL;
static IMP gOrigInteractionLayout = NULL;

static void DYXHooked_winAdd(id self, SEL _cmd, UIView *subview) {
    if (gOrigWinAdd) ((void (*)(id, SEL, UIView *))gOrigWinAdd)(self, _cmd, subview);
    DYXAttachTwoFinger((UIWindow *)self);
    DYXScheduleScan();
}

static void DYXHooked_viewDidMove(id self, SEL _cmd) {
    if (gOrigViewDidMove) ((void (*)(id, SEL))gOrigViewDidMove)(self, _cmd);
    NSString *c = NSStringFromClass([self class]);
    if ([c hasPrefix:@"AWE"] || [c containsString:@"Feed"] ||
        [c containsString:@"TabBar"] || [c containsString:@"Progress"] ||
        [c containsString:@"Indicator"] || [c containsString:@"Interaction"]) {
        DYXScheduleScan();
    }
}

static void DYXHooked_cellLayout(id self, SEL _cmd) {
    if (gOrigCellLayout) ((void (*)(id, SEL))gOrigCellLayout)(self, _cmd);
    DYXScheduleScan();
}

static void DYXHooked_tableLayout(id self, SEL _cmd) {
    if (gOrigTableLayout) ((void (*)(id, SEL))gOrigTableLayout)(self, _cmd);
    DYXScheduleScan();
}

static void DYXHooked_topLayout(id self, SEL _cmd) {
    if (gOrigTopLayout) ((void (*)(id, SEL))gOrigTopLayout)(self, _cmd);
    DYXScheduleScan();
}

static void DYXHooked_bottomLayout(id self, SEL _cmd) {
    if (gOrigBottomLayout) ((void (*)(id, SEL))gOrigBottomLayout)(self, _cmd);
    DYXScheduleScan();
}

static void DYXHooked_interactionLayout(id self, SEL _cmd) {
    if (gOrigInteractionLayout) ((void (*)(id, SEL))gOrigInteractionLayout)(self, _cmd);
    DYXScheduleScan();
}

static void DYXInstallHooks(void) {
    static BOOL done = NO;
    if (done) return;
    done = YES;

    Class win = objc_getClass("UIWindow");
    if (win) DYXSwizzle(win, @selector(didAddSubview:), (IMP)DYXHooked_winAdd, &gOrigWinAdd);

    Class view = objc_getClass("UIView");
    if (view) DYXSwizzle(view, @selector(didMoveToWindow), (IMP)DYXHooked_viewDidMove, &gOrigViewDidMove);

    Class cell = objc_getClass("AWEFeedViewCell");
    if (cell) DYXSwizzle(cell, @selector(layoutSubviews), (IMP)DYXHooked_cellLayout, &gOrigCellLayout);

    Class table = objc_getClass("AWEFeedTableView");
    if (table) DYXSwizzle(table, @selector(layoutSubviews), (IMP)DYXHooked_tableLayout, &gOrigTableLayout);

    Class top = objc_getClass("AWEFeedTopBarContainer");
    if (top) DYXSwizzle(top, @selector(layoutSubviews), (IMP)DYXHooked_topLayout, &gOrigTopLayout);

    Class bottom = objc_getClass("AWENormalModeTabBar");
    if (bottom) DYXSwizzle(bottom, @selector(layoutSubviews), (IMP)DYXHooked_bottomLayout, &gOrigBottomLayout);

    Class inter = objc_getClass("AWEPlayInteractionViewController");
    if (inter) DYXSwizzle(inter, @selector(viewDidLayoutSubviews), (IMP)DYXHooked_interactionLayout, &gOrigInteractionLayout);
}

#pragma mark - Init

__attribute__((constructor))
static void DYXInit(void) {
    @autoreleasepool {
        DYXInstallHooks();
        for (UIWindow *w in UIApplication.sharedApplication.windows) DYXAttachTwoFinger(w);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            DYXInstallHooks();
            for (UIWindow *w in UIApplication.sharedApplication.windows) DYXAttachTwoFinger(w);
            DYXScheduleScan();
        });
    }
}
