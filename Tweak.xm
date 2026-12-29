// Tweak.xm
// DYXPlayControl - 诊断增强版

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>

static NSString * const kDYXConfigChanged = @"kDYXConfigChanged";

typedef NS_ENUM(NSInteger, DYXElementType) {
    DYXElementAvatar = 0,
    DYXElementNickname,
    DYXElementVerifyBadge,
    DYXElementDouyinID,
    DYXElementTimeLocation,
    DYXElementDescription,
    DYXElementProgressBar,
    DYXElementInteractionBar,
    DYXElementCount
};

@interface DYXStore : NSObject
+ (instancetype)shared;
- (BOOL)xEnabled;
- (void)setXEnabled:(BOOL)v;
- (CGFloat)offsetX:(DYXElementType)t;
- (CGFloat)offsetY:(DYXElementType)t;
- (CGFloat)scale:(DYXElementType)t;
- (CGFloat)alpha:(DYXElementType)t;
- (void)setOffsetX:(CGFloat)v type:(DYXElementType)t;
- (void)setOffsetY:(CGFloat)v type:(DYXElementType)t;
- (void)setScale:(CGFloat)v type:(DYXElementType)t;
- (void)setAlpha:(CGFloat)v type:(DYXElementType)t;
- (void)resetType:(DYXElementType)t;
- (void)resetAll;
- (void)syncTypeToAll:(DYXElementType)t;
- (void)applyTopLeftPreset;
@end

@implementation DYXStore

+ (instancetype)shared {
    static DYXStore *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [DYXStore new]; });
    return s;
}

- (NSUserDefaults *)ud { return [NSUserDefaults standardUserDefaults]; }
- (NSString *)prefix:(DYXElementType)t { return [NSString stringWithFormat:@"dyx_e_%ld_", (long)t]; }
- (void)notify {
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:kDYXConfigChanged object:nil];
}

- (BOOL)xEnabled {
    id v = [[self ud] objectForKey:@"dyx_enable"];
    return v ? [v boolValue] : YES;
}
- (void)setXEnabled:(BOOL)v {
    [[self ud] setBool:v forKey:@"dyx_enable"];
    [self notify];
}

- (CGFloat)offsetX:(DYXElementType)t {
    id v = [[self ud] objectForKey:[[self prefix:t] stringByAppendingString:@"x"]];
    return v ? [v doubleValue] : 0;
}
- (CGFloat)offsetY:(DYXElementType)t {
    id v = [[self ud] objectForKey:[[self prefix:t] stringByAppendingString:@"y"]];
    return v ? [v doubleValue] : 0;
}
- (CGFloat)scale:(DYXElementType)t {
    id v = [[self ud] objectForKey:[[self prefix:t] stringByAppendingString:@"s"]];
    return v ? [v doubleValue] : 1.0;
}
- (CGFloat)alpha:(DYXElementType)t {
    id v = [[self ud] objectForKey:[[self prefix:t] stringByAppendingString:@"a"]];
    return v ? [v doubleValue] : 1.0;
}

- (void)setOffsetX:(CGFloat)v type:(DYXElementType)t {
    [[self ud] setDouble:v forKey:[[self prefix:t] stringByAppendingString:@"x"]];
    [self notify];
}
- (void)setOffsetY:(CGFloat)v type:(DYXElementType)t {
    [[self ud] setDouble:v forKey:[[self prefix:t] stringByAppendingString:@"y"]];
    [self notify];
}
- (void)setScale:(CGFloat)v type:(DYXElementType)t {
    [[self ud] setDouble:v forKey:[[self prefix:t] stringByAppendingString:@"s"]];
    [self notify];
}
- (void)setAlpha:(CGFloat)v type:(DYXElementType)t {
    [[self ud] setDouble:v forKey:[[self prefix:t] stringByAppendingString:@"a"]];
    [self notify];
}

- (void)resetType:(DYXElementType)t {
    NSUserDefaults *ud = [self ud];
    NSString *p = [self prefix:t];
    [ud removeObjectForKey:[p stringByAppendingString:@"x"]];
    [ud removeObjectForKey:[p stringByAppendingString:@"y"]];
    [ud removeObjectForKey:[p stringByAppendingString:@"s"]];
    [ud removeObjectForKey:[p stringByAppendingString:@"a"]];
    [self notify];
}

- (void)resetAll {
    for (NSInteger _t = 0; _t < (NSInteger)DYXElementCount; _t++) {
        NSUserDefaults *ud = [self ud];
        NSString *p = [self prefix:(DYXElementType)_t];
        [ud removeObjectForKey:[p stringByAppendingString:@"x"]];
        [ud removeObjectForKey:[p stringByAppendingString:@"y"]];
        [ud removeObjectForKey:[p stringByAppendingString:@"s"]];
        [ud removeObjectForKey:[p stringByAppendingString:@"a"]];
    }
    [self notify];
}

- (void)syncTypeToAll:(DYXElementType)t {
    CGFloat x = [self offsetX:t], y = [self offsetY:t], s = [self scale:t], a = [self alpha:t];
    for (NSInteger _i = 0; _i < (NSInteger)DYXElementCount; _i++) {
        DYXElementType i = (DYXElementType)_i;
        [[self ud] setDouble:x forKey:[[self prefix:i] stringByAppendingString:@"x"]];
        [[self ud] setDouble:y forKey:[[self prefix:i] stringByAppendingString:@"y"]];
        [[self ud] setDouble:s forKey:[[self prefix:i] stringByAppendingString:@"s"]];
        [[self ud] setDouble:a forKey:[[self prefix:i] stringByAppendingString:@"a"]];
    }
    [self notify];
}

- (void)applyTopLeftPreset {
    [self setOffsetX:-150 type:DYXElementAvatar];
    [self setOffsetY:-240 type:DYXElementAvatar];
    [self setScale:0.88 type:DYXElementAvatar];
    [self setOffsetX:-95 type:DYXElementNickname];
    [self setOffsetY:-242 type:DYXElementNickname];
    [self setOffsetX:-95 type:DYXElementVerifyBadge];
    [self setOffsetY:-222 type:DYXElementVerifyBadge];
    [self setOffsetX:-95 type:DYXElementDouyinID];
    [self setOffsetY:-202 type:DYXElementDouyinID];
    [self setOffsetX:-95 type:DYXElementTimeLocation];
    [self setOffsetY:-182 type:DYXElementTimeLocation];
    [self setOffsetX:0 type:DYXElementDescription];
    [self setOffsetY:-18 type:DYXElementDescription];
    [self notify];
}

@end

static UIWindow *DYXKeyWindow(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)scene).windows) {
            if (w.isKeyWindow) return w;
        }
    }
    return UIApplication.sharedApplication.windows.firstObject;
}

static void DYXRefreshAllPlayViews(void) {
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        [w setNeedsLayout];
        [w layoutIfNeeded];
    }
}

static const void *kDYXModifiedKey = &kDYXModifiedKey;
static const void *kDYXOrigAlphaKey = &kDYXOrigAlphaKey;
static __weak UIView *gDYXLastPlayRoot = nil;

static void DYXApplyTransformSafe(UIView *view, DYXElementType type) {
    if (!view) return;
    DYXStore *st = [DYXStore shared];

    if (![st xEnabled]) {
        if ([objc_getAssociatedObject(view, kDYXModifiedKey) boolValue]) {
            view.transform = CGAffineTransformIdentity;
            NSNumber *origA = objc_getAssociatedObject(view, kDYXOrigAlphaKey);
            view.alpha = origA ? origA.doubleValue : 1.0;
            objc_setAssociatedObject(view, kDYXModifiedKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return;
    }

    if (!objc_getAssociatedObject(view, kDYXOrigAlphaKey)) {
        objc_setAssociatedObject(view, kDYXOrigAlphaKey, @(view.alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    CGFloat x = [st offsetX:type], y = [st offsetY:type];
    CGFloat s = [st scale:type], a = [st alpha:type];
    CGAffineTransform t = CGAffineTransformMakeTranslation(x, y);
    t = CGAffineTransformScale(t, s, s);
    view.transform = t;
    view.alpha = a;
    objc_setAssociatedObject(view, kDYXModifiedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static DYXElementType DYXMatchElement(UIView *v) {
    NSString *cls = NSStringFromClass(v.class);
    if (cls.length == 0) return (DYXElementType)-1;

    // 跳过屏幕级大容器，避免整体位移
    UIWindow *kw = DYXKeyWindow();
    if (kw && v != kw && v.bounds.size.width >= kw.bounds.size.width * 0.9 && v.bounds.size.height >= kw.bounds.size.height * 0.4) {
        return (DYXElementType)-1;
    }

    if ([cls containsString:@"Progress"] || [cls containsString:@"Seek"]) return DYXElementProgressBar;
    if ([cls containsString:@"Interaction"] || [cls containsString:@"BottomBar"] || [cls containsString:@"ToolBar"]) return DYXElementInteractionBar;
    if ([cls containsString:@"Verify"] || [cls containsString:@"BlueV"] || [cls containsString:@"Cert"]) return DYXElementVerifyBadge;
    if ([cls containsString:@"ShortID"] || [cls containsString:@"DouyinID"] || [cls containsString:@"UniqueId"] || [cls containsString:@"UserID"]) return DYXElementDouyinID;
    if ([cls containsString:@"PublishTime"] || [cls containsString:@"TimeLocation"] || [cls containsString:@"IPLabel"]) return DYXElementTimeLocation;
    if ([cls containsString:@"Nickname"] || [cls containsString:@"UserName"]) return DYXElementNickname;
    if ([cls containsString:@"Avatar"] || [cls containsString:@"HeaderImage"]) return DYXElementAvatar;
    if ([cls containsString:@"Description"] || [cls containsString:@"Caption"] || [cls containsString:@"DescLabel"]) return DYXElementDescription;
    return (DYXElementType)-1;
}

static void DYXApplyToSubtree(UIView *root, NSMutableSet<NSNumber *> *matched) {
    if (!root) return;
    DYXElementType t = DYXMatchElement(root);
    if (t != (DYXElementType)-1 && ![matched containsObject:@(t)]) {
        DYXApplyTransformSafe(root, t);
        [matched addObject:@(t)];
    }
    for (UIView *sub in root.subviews) DYXApplyToSubtree(sub, matched);
}

static void DYXApplyToPlayRoot(UIView *root) {
    UIView *target = root ?: gDYXLastPlayRoot;
    if (!target) return;
    NSMutableSet<NSNumber *> *matched = [NSMutableSet set];
    DYXApplyToSubtree(target, matched);
}

static void DYXScanWindows(void) {
    if (![[DYXStore shared] xEnabled]) return;
    for (UIWindow *w in UIApplication.sharedApplication.windows) {
        NSMutableSet<NSNumber *> *matched = [NSMutableSet set];
        DYXApplyToSubtree(w, matched);
    }
}

static void DYXScheduleScan(void) {
    static NSTimeInterval last = 0;
    NSTimeInterval now = CFAbsoluteTimeGetCurrent();
    if (now - last < 0.6) return;
    last = now;
    dispatch_async(dispatch_get_main_queue(), ^{
        DYXScanWindows();
    });
}

#pragma mark - 诊断类名

static NSString *DYXBuildDiagText(void) {
    NSMutableString *out = [NSMutableString string];
    UIWindow *win = DYXKeyWindow();
    if (!win) return @"未找到 keyWindow";

    [out appendFormat:@"KeyWindow: %@\nframe: %@\n\n", NSStringFromClass(win.class), NSStringFromCGRect(win.bounds)];

    UIViewController *vc = win.rootViewController;
    NSInteger d = 0;
    while (vc && d < 12) {
        [out appendFormat:@"VC[%ld]: %@ | view=%@\n", (long)d, NSStringFromClass(vc.class), NSStringFromClass(vc.view.class)];
        vc = vc.presentedViewController;
        d++;
    }

    NSMutableSet *classes = [NSMutableSet set];
    NSMutableArray *stack = [NSMutableArray arrayWithObject:win];
    NSInteger visited = 0;
    [out appendString:@"\n--- 文本/按钮 ---\n"];

    while (stack.count > 0 && visited < 800) {
        UIView *v = stack.lastObject;
        [stack removeLastObject];
        if (![v isKindOfClass:[UIView class]]) continue;
        visited++;

        NSString *cls = NSStringFromClass(v.class);
        if (cls.length > 0) [classes addObject:cls];

        if ([v isKindOfClass:[UILabel class]] || [v isKindOfClass:[UIButton class]]) {
            NSString *txt = @"";
            if ([v isKindOfClass:[UILabel class]]) txt = ((UILabel *)v).text ?: @"";
            else txt = ((UIButton *)v).titleLabel.text ?: @"";
            if (txt.length > 0 && txt.length < 40) {
                [out appendFormat:@"TEXT: %@ | cls=%@ | frame=%@\n", txt, cls, NSStringFromCGRect(v.frame)];
            }
        }

        NSArray *subs = v.subviews;
        for (NSInteger i = (NSInteger)subs.count - 1; i >= 0; i--) {
            [stack addObject:subs[i]];
        }
    }

    [out appendFormat:@"\n--- 不重复类名 (%lu) ---\n", (unsigned long)classes.count];
    NSArray *sorted = [[classes allObjects] sortedArrayUsingSelector:@selector(compare:)];
    for (NSString *c in sorted) {
        [out appendFormat:@"%@\n", c];
    }

    return out;
}

@interface DYXDiagVC : UIViewController
@property (nonatomic, copy) NSString *diagText;
@end

@implementation DYXDiagVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"页面类名诊断";
    self.view.backgroundColor = [UIColor colorWithWhite:0.08 alpha:1];

    UITextView *tv = [[UITextView alloc] initWithFrame:self.view.bounds];
    tv.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tv.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1];
    tv.textColor = UIColor.whiteColor;
    tv.font = [UIFont systemFontOfSize:12];
    tv.editable = NO;
    tv.text = self.diagText ?: @"";
    [self.view addSubview:tv];

    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"复制"
                                         style:UIBarButtonItemStyleDone
                                        target:self
                                        action:@selector(copyDiag)];
}

- (void)copyDiag {
    UIPasteboard.generalPasteboard.string = self.diagText ?: @"";
}
@end

#pragma mark - 调节面板

@interface DYXAdjustPanelVC : UIViewController {
    DYXElementType _current;
    UIScrollView *_tabScroll;
    NSMutableArray *_tabBtns;
    UISlider *_sx, *_sy, *_ss, *_sa;
    UILabel *_lx, *_ly, *_ls, *_la;
}
@end

@implementation DYXAdjustPanelVC

- (NSArray *)tabTitles {
    return @[@"头像", @"昵称", @"认证蓝标", @"抖音号", @"时间属地", @"文案", @"进度条", @"互动栏"];
}

- (UISlider *)addSliderTo:(UIView *)card y:(CGFloat *)y title:(NSString *)t min:(CGFloat)mn max:(CGFloat)mx slot:(NSInteger)slot {
    UILabel *lab = [[UILabel alloc] initWithFrame:CGRectMake(18, *y, 200, 22)];
    lab.text = t;
    lab.textColor = [UIColor colorWithWhite:1 alpha:0.92];
    lab.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [card addSubview:lab];

    UILabel *val = [[UILabel alloc] initWithFrame:CGRectMake(card.bounds.size.width - 100, *y, 82, 22)];
    val.textAlignment = NSTextAlignmentRight;
    val.textColor = [UIColor colorWithWhite:1 alpha:0.95];
    val.font = [UIFont monospacedDigitSystemFontOfSize:13 weight:UIFontWeightMedium];
    [card addSubview:val];

    if (slot == 0) _lx = val;
    else if (slot == 1) _ly = val;
    else if (slot == 2) _ls = val;
    else if (slot == 3) _la = val;

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(18, *y + 24, card.bounds.size.width - 36, 30)];
    sl.minimumValue = mn;
    sl.maximumValue = mx;
    [sl addTarget:self action:@selector(sliderChange:) forControlEvents:UIControlEventValueChanged];
    [card addSubview:sl];
    *y += 62;
    return sl;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;

    UIView *card = [[UIView alloc] initWithFrame:CGRectMake(12, 60, self.view.bounds.size.width - 24, 360)];
    card.backgroundColor = [UIColor colorWithWhite:0.16 alpha:0.82];
    card.layer.cornerRadius = 24;
    card.clipsToBounds = YES;
    [self.view addSubview:card];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16, 22, 110, 28)];
    title.text = @"X 样式调节";
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont boldSystemFontOfSize:16];
    [card addSubview:title];

    NSArray *topTitles = @[@"首页", @"全部同步", @"全重置", @"重置", @"完成"];
    CGFloat bx = card.bounds.size.width - 12;
    for (NSInteger i = topTitles.count - 1; i >= 0; i--) {
        UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
        CGFloat w = (i == 0) ? 46 : 60;
        bx -= w;
        btn.frame = CGRectMake(bx, 20, w, 30);
        btn.backgroundColor = [UIColor colorWithWhite:1 alpha:0.16];
        btn.layer.cornerRadius = 15;
        [btn setTitle:topTitles[i] forState:UIControlStateNormal];
        [btn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        btn.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
        btn.tag = i;
        [btn addTarget:self action:@selector(topTap:) forControlEvents:UIControlEventTouchUpInside];
        [card addSubview:btn];
        bx -= 6;
    }

    _tabScroll = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 56, card.bounds.size.width, 42)];
    _tabScroll.showsHorizontalScrollIndicator = NO;
    [card addSubview:_tabScroll];

    _tabBtns = [NSMutableArray array];
    NSArray *titles = [self tabTitles];
    CGFloat tx = 12;
    for (NSInteger i = 0; i < titles.count; i++) {
        UIButton *b = [UIButton buttonWithType:UIButtonTypeSystem];
        CGFloat w = [titles[i] length] * 15 + 24;
        b.frame = CGRectMake(tx, 4, w, 32);
        b.layer.cornerRadius = 16;
        [b setTitle:titles[i] forState:UIControlStateNormal];
        b.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        b.tag = i;
        [b addTarget:self action:@selector(tabTap:) forControlEvents:UIControlEventTouchUpInside];
        [_tabScroll addSubview:b];
        [_tabBtns addObject:b];
        tx += w + 8;
    }
    _tabScroll.contentSize = CGSizeMake(tx, 42);

    CGFloat sy = 106;
    _sx = [self addSliderTo:card y:&sy title:@"左右偏移 X" min:-300 max:300 slot:0];
    _sy = [self addSliderTo:card y:&sy title:@"上下偏移 Y" min:-600 max:600 slot:1];
    _ss = [self addSliderTo:card y:&sy title:@"缩放比例" min:0.3 max:2.0 slot:2];
    _sa = [self addSliderTo:card y:&sy title:@"透明度" min:0.0 max:1.0 slot:3];

    [self selectType:DYXElementAvatar];
}

- (void)selectType:(DYXElementType)t {
    _current = t;
    for (UIButton *b in _tabBtns) {
        BOOL sel = (b.tag == t);
        b.backgroundColor = sel ? UIColor.whiteColor : [UIColor colorWithWhite:1 alpha:0.14];
        [b setTitleColor:(sel ? UIColor.blackColor : UIColor.whiteColor) forState:UIControlStateNormal];
    }
    DYXStore *st = [DYXStore shared];
    _sx.value = [st offsetX:t];
    _sy.value = [st offsetY:t];
    _ss.value = [st scale:t];
    _sa.value = [st alpha:t];
    _lx.text = [NSString stringWithFormat:@"%.0f pt", _sx.value];
    _ly.text = [NSString stringWithFormat:@"%.0f pt", _sy.value];
    _ls.text = [NSString stringWithFormat:@"%.0f%%", _ss.value * 100];
    _la.text = [NSString stringWithFormat:@"%.0f%%", _sa.value * 100];
}

- (void)sliderChange:(UISlider *)sl {
    DYXStore *st = [DYXStore shared];
    if (sl == _sx) [st setOffsetX:sl.value type:_current];
    else if (sl == _sy) [st setOffsetY:sl.value type:_current];
    else if (sl == _ss) [st setScale:sl.value type:_current];
    else if (sl == _sa) [st setAlpha:sl.value type:_current];
    [self selectType:_current];
    DYXScanWindows();
}

- (void)tabTap:(UIButton *)b { [self selectType:(DYXElementType)b.tag]; }

- (void)topTap:(UIButton *)b {
    DYXStore *st = [DYXStore shared];
    if (b.tag == 0) [st applyTopLeftPreset];
    else if (b.tag == 1) [st syncTypeToAll:_current];
    else if (b.tag == 2) [st resetAll];
    else if (b.tag == 3) [st resetType:_current];
    else if (b.tag == 4) [self dismissViewControllerAnimated:YES completion:nil];
    [self selectType:_current];
    DYXScanWindows();
}

@end

#pragma mark - 主设置页

@interface DYXMainVC : UITableViewController
@end

@implementation DYXMainVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"X 样式播放界面";
    self.tableView.backgroundColor = [UIColor colorWithWhite:0.08 alpha:1];
}

- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)sec {
    return 4;
}

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    cell.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1];
    cell.textLabel.textColor = UIColor.whiteColor;
    cell.detailTextLabel.textColor = [UIColor colorWithWhite:1 alpha:0.6];

    DYXStore *st = [DYXStore shared];
    if (ip.row == 0) {
        cell.textLabel.text = @"启用 X 样式播放界面";
        UISwitch *sw = [UISwitch new];
        sw.on = [st xEnabled];
        [sw addTarget:self action:@selector(swChange:) forControlEvents:UIControlEventValueChanged];
        cell.accessoryView = sw;
    } else if (ip.row == 1) {
        cell.textLabel.text = @"X 样式调节面板";
        cell.detailTextLabel.text = @"偏移 / 缩放 / 透明度";
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else if (ip.row == 2) {
        cell.textLabel.text = @"诊断：查看当前页面类名";
        cell.detailTextLabel.text = @"点进去可复制";
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else {
        cell.textLabel.text = @"恢复全部默认";
        cell.textLabel.textColor = [UIColor systemRedColor];
    }
    return cell;
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone
                                                      target:self
                                                      action:@selector(closeSelf)];
}

- (void)closeSelf {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)swChange:(UISwitch *)sw {
    [[DYXStore shared] setXEnabled:sw.on];
    DYXRefreshAllPlayViews();
}

- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    [tv deselectRowAtIndexPath:ip animated:YES];

    if (ip.row == 1) {
        DYXAdjustPanelVC *vc = [DYXAdjustPanelVC new];
        vc.modalPresentationStyle = UIModalPresentationOverFullScreen;
        [self presentViewController:vc animated:YES completion:nil];
    } else if (ip.row == 2) {
        NSString *text = DYXBuildDiagText();
        UIPasteboard.generalPasteboard.string = text;
        DYXDiagVC *vc = [DYXDiagVC new];
        vc.diagText = text;
        [self.navigationController pushViewController:vc animated:YES];
    } else if (ip.row == 3) {
        [[DYXStore shared] resetAll];
        [tv reloadData];
        DYXRefreshAllPlayViews();
    }
}

@end

#pragma mark - 悬浮按钮

static const NSInteger kDYXFloatTag = 0xD7A1001;

@interface DYXFloatingButton : UIButton
@property (nonatomic, assign) CGPoint lastPanPoint;
@end

@implementation DYXFloatingButton

- (instancetype)initWithFrame:(CGRect)frame {
    if (self = [super initWithFrame:frame]) {
        self.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.75];
        self.layer.cornerRadius = frame.size.width / 2.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.35].CGColor;
        self.clipsToBounds = YES;
        [self setTitle:@"X" forState:UIControlStateNormal];
        [self setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
        self.titleLabel.font = [UIFont boldSystemFontOfSize:16];
        [self addTarget:self action:@selector(tapSelf) forControlEvents:UIControlEventTouchUpInside];
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [self addGestureRecognizer:pan];
    }
    return self;
}

- (void)tapSelf {
    UIViewController *top = DYXKeyWindow().rootViewController;
    while (top.presentedViewController) top = top.presentedViewController;
    if ([top isKindOfClass:[UINavigationController class]])
        top = ((UINavigationController *)top).topViewController ?: top;

    DYXMainVC *vc = [DYXMainVC new];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationFormSheet;
    [top presentViewController:nav animated:YES completion:nil];
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    if (pan.state == UIGestureRecognizerStateBegan) self.lastPanPoint = self.center;
    CGPoint tr = [pan translationInView:self.superview];
    self.center = CGPointMake(self.lastPanPoint.x + tr.x, self.lastPanPoint.y + tr.y);
    if (pan.state == UIGestureRecognizerStateEnded && self.superview) {
        CGRect b = self.superview.bounds;
        CGFloat x = MIN(MAX(self.center.x, self.bounds.size.width / 2), b.size.width - self.bounds.size.width / 2);
        CGFloat y = MIN(MAX(self.center.y, 80), b.size.height - 80);
        self.center = CGPointMake(x, y);
    }
}

@end

static void DYXInstallFloatingButton(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        UIWindow *w = DYXKeyWindow();
        if (!w || [w viewWithTag:kDYXFloatTag]) return;
        DYXFloatingButton *btn = [[DYXFloatingButton alloc] initWithFrame:CGRectMake(w.bounds.size.width - 58, 140, 44, 44)];
        btn.tag = kDYXFloatTag;
        [w addSubview:btn];
    });
}

#pragma mark - Hook

static IMP gOrigViewDidLayout = NULL;
static IMP gOrigWinDidAddSubview = NULL;

static void DYXHooked_viewDidLayoutSubviews(id self, SEL _cmd) {
    if (gOrigViewDidLayout) ((void (*)(id, SEL))gOrigViewDidLayout)(self, _cmd);
    if (![NSThread isMainThread]) return;
    UIView *v = [(UIViewController *)self view];
    if (v) {
        gDYXLastPlayRoot = v;
        if ([[DYXStore shared] xEnabled]) {
            DYXApplyToPlayRoot(v);
        }
    }
}

static void DYXHooked_didAddSubview(id self, SEL _cmd, UIView *view) {
    if (gOrigWinDidAddSubview) ((void (*)(id, SEL, UIView *))gOrigWinDidAddSubview)(self, _cmd, view);
    if (![NSThread isMainThread]) return;
    DYXScheduleScan();
}

static void DYXSwizzle(Class cls, SEL sel, IMP newImp, IMP *outOrig) {
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    *outOrig = method_setImplementation(m, newImp);
}

static void DYXInstallHooks(void) {
    static BOOL done = NO;
    if (done) return;
    done = YES;

    Class winCls = objc_getClass("UIWindow");
    if (winCls) {
        DYXSwizzle(winCls, @selector(didAddSubview:), (IMP)DYXHooked_didAddSubview, &gOrigWinDidAddSubview);
    }

    // 动态挂 UIViewController 的 viewDidLayoutSubviews 到播放页子类（不写死类名文本）
    Class playCls = objc_getClass("AWEPlayInteractionViewController");
    if (playCls) {
        DYXSwizzle(playCls, @selector(viewDidLayoutSubviews), (IMP)DYXHooked_viewDidLayoutSubviews, &gOrigViewDidLayout);
    }
}

__attribute__((constructor))
static void DYXInit(void) {
    @autoreleasepool {
        [[NSNotificationCenter defaultCenter]
            addObserverForName:kDYXConfigChanged
                        object:nil
                         queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification *note) {
                        DYXScanWindows();
                    }];

        DYXInstallHooks();

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            DYXInstallHooks();
            DYXInstallFloatingButton();
        });
    }
}
