// Tweak.xm
// DYXPlayControl v6.1 - 修复灰色大块 / 面板找不到 / 调节弹回

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <math.h>

static NSString * const kDYXChanged = @"kDYXChanged";
static NSString * const kDYXForceKey = @"kDYXForceKey";

typedef NS_ENUM(NSInteger, DYXTag) {
    DYXTagAvatar = 0,
    DYXTagNickname,
    DYXTagVerify,
    DYXTagDouyinID,
    DYXTagTimeArea,
    DYXTagFollow,
    DYXTagDesc,
    DYXTagInteractionPlain,
    DYXTagInteractionLiquid,
    DYXTagAudio,
    DYXTagIcons,
    DYXTagProgress,
    DYXTagAuthorRow,
    DYXTagCount
};

#pragma mark - Store

@interface DYXStore : NSObject
+ (instancetype)shared;
- (BOOL)enabled; - (void)setEnabled:(BOOL)v;
- (NSInteger)liquidType; - (void)setLiquidType:(NSInteger)v;
- (NSInteger)iconStyle; - (void)setIconStyle:(NSInteger)v;
- (NSInteger)customIcon; - (void)setCustomIcon:(NSInteger)v;
- (NSArray<NSNumber *> *)order; - (void)setOrder:(NSArray<NSNumber *> *)arr;
- (NSInteger)audioPos; - (void)setAudioPos:(NSInteger)v;
- (BOOL)insRing; - (void)setInsRing:(BOOL)v;
- (NSInteger)verifyStyle; - (void)setVerifyStyle:(NSInteger)v;
- (BOOL)hideLike; - (void)setHideLike:(BOOL)v;
- (BOOL)hideComment; - (void)setHideComment:(BOOL)v;
- (BOOL)hideFavorite; - (void)setHideFavorite:(BOOL)v;
- (BOOL)hideShare; - (void)setHideShare:(BOOL)v;

- (CGFloat)x:(DYXTag)t; - (void)setX:(CGFloat)v tag:(DYXTag)t;
- (CGFloat)y:(DYXTag)t; - (void)setY:(CGFloat)v tag:(DYXTag)t;
- (CGFloat)scale:(DYXTag)t; - (void)setScale:(CGFloat)v tag:(DYXTag)t;
- (CGFloat)alpha:(DYXTag)t; - (void)setAlpha:(CGFloat)v tag:(DYXTag)t;
- (void)resetTag:(DYXTag)t;
- (void)resetAll;
@end

@implementation DYXStore
+ (instancetype)shared {
    static DYXStore *s; static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [DYXStore new]; });
    return s;
}
- (NSUserDefaults *)ud { return [NSUserDefaults standardUserDefaults]; }
- (void)notify {
    [[self ud] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:kDYXChanged object:nil];
}
- (BOOL)enabled { id v=[[self ud] objectForKey:@"dyx61_en"]; return v?[v boolValue]:YES; }
- (void)setEnabled:(BOOL)v { [[self ud] setBool:v forKey:@"dyx61_en"]; [self notify]; }
- (NSInteger)liquidType { return [[self ud] integerForKey:@"dyx61_liquid"]; }
- (void)setLiquidType:(NSInteger)v { [[self ud] setInteger:v forKey:@"dyx61_liquid"]; [self notify]; }
- (NSInteger)iconStyle { return [[self ud] integerForKey:@"dyx61_iconstyle"]; }
- (void)setIconStyle:(NSInteger)v { [[self ud] setInteger:v forKey:@"dyx61_iconstyle"]; [self notify]; }
- (NSInteger)customIcon { return [[self ud] integerForKey:@"dyx61_customicon"]; }
- (void)setCustomIcon:(NSInteger)v { [[self ud] setInteger:v forKey:@"dyx61_customicon"]; [self notify]; }
- (NSArray<NSNumber *> *)order {
    NSArray *a=[[self ud] arrayForKey:@"dyx61_order"];
    if (a.count==4) return a;
    return @[@0,@1,@2,@3];
}
- (void)setOrder:(NSArray<NSNumber *> *)arr {
    if (arr.count!=4) return;
    [[self ud] setObject:arr forKey:@"dyx61_order"];
    [self notify];
}
- (NSInteger)audioPos { return [[self ud] integerForKey:@"dyx61_audiopos"]; }
- (void)setAudioPos:(NSInteger)v { [[self ud] setInteger:v forKey:@"dyx61_audiopos"]; [self notify]; }
- (BOOL)insRing { return [[self ud] boolForKey:@"dyx61_insring"]; }
- (void)setInsRing:(BOOL)v { [[self ud] setBool:v forKey:@"dyx61_insring"]; [self notify]; }
- (NSInteger)verifyStyle { return [[self ud] integerForKey:@"dyx61_verify"]; }
- (void)setVerifyStyle:(NSInteger)v { [[self ud] setInteger:v forKey:@"dyx61_verify"]; [self notify]; }
- (BOOL)hideLike { return [[self ud] boolForKey:@"dyx61_hlike"]; }
- (void)setHideLike:(BOOL)v { [[self ud] setBool:v forKey:@"dyx61_hlike"]; [self notify]; }
- (BOOL)hideComment { return [[self ud] boolForKey:@"dyx61_hcomment"]; }
- (void)setHideComment:(BOOL)v { [[self ud] setBool:v forKey:@"dyx61_hcomment"]; [self notify]; }
- (BOOL)hideFavorite { return [[self ud] boolForKey:@"dyx61_hfav"]; }
- (void)setHideFavorite:(BOOL)v { [[self ud] setBool:v forKey:@"dyx61_hfav"]; [self notify]; }
- (BOOL)hideShare { return [[self ud] boolForKey:@"dyx61_hshare"]; }
- (void)setHideShare:(BOOL)v { [[self ud] setBool:v forKey:@"dyx61_hshare"]; [self notify]; }

- (NSString *)p:(DYXTag)t { return [NSString stringWithFormat:@"dyx61_t%ld_",(long)t]; }
- (CGFloat)num:(NSString *)k def:(CGFloat)d { id v=[[self ud] objectForKey:k]; return v?[v doubleValue]:d; }
- (CGFloat)x:(DYXTag)t { return [self num:[[self p:t] stringByAppendingString:@"x"] def:0]; }
- (CGFloat)y:(DYXTag)t { return [self num:[[self p:t] stringByAppendingString:@"y"] def:0]; }
- (CGFloat)scale:(DYXTag)t { return [self num:[[self p:t] stringByAppendingString:@"s"] def:1.0]; }
- (CGFloat)alpha:(DYXTag)t { return [self num:[[self p:t] stringByAppendingString:@"a"] def:1.0]; }
- (void)setX:(CGFloat)v tag:(DYXTag)t { [[self ud] setDouble:v forKey:[[self p:t] stringByAppendingString:@"x"]]; [self notify]; }
- (void)setY:(CGFloat)v tag:(DYXTag)t { [[self ud] setDouble:v forKey:[[self p:t] stringByAppendingString:@"y"]]; [self notify]; }
- (void)setScale:(CGFloat)v tag:(DYXTag)t { [[self ud] setDouble:v forKey:[[self p:t] stringByAppendingString:@"s"]]; [self notify]; }
- (void)setAlpha:(CGFloat)v tag:(DYXTag)t { [[self ud] setDouble:v forKey:[[self p:t] stringByAppendingString:@"a"]]; [self notify]; }

- (void)resetTag:(DYXTag)t {
    NSUserDefaults *u=[self ud]; NSString *p=[self p:t];
    [u removeObjectForKey:[p stringByAppendingString:@"x"]];
    [u removeObjectForKey:[p stringByAppendingString:@"y"]];
    [u removeObjectForKey:[p stringByAppendingString:@"s"]];
    [u removeObjectForKey:[p stringByAppendingString:@"a"]];
    [self notify];
}
- (void)resetAll {
    NSUserDefaults *u=[self ud];
    for (NSInteger i=0;i<DYXTagCount;i++) {
        NSString *p=[self p:(DYXTag)i];
        [u removeObjectForKey:[p stringByAppendingString:@"x"]];
        [u removeObjectForKey:[p stringByAppendingString:@"y"]];
        [u removeObjectForKey:[p stringByAppendingString:@"s"]];
        [u removeObjectForKey:[p stringByAppendingString:@"a"]];
    }
    for (NSString *k in @[@"dyx61_liquid",@"dyx61_iconstyle",@"dyx61_customicon",
                          @"dyx61_order",@"dyx61_audiopos",@"dyx61_insring",@"dyx61_verify",
                          @"dyx61_hlike",@"dyx61_hcomment",@"dyx61_hfav",@"dyx61_hshare"]) {
        [u removeObjectForKey:k];
    }
    [self notify];
}
@end

#pragma mark - Helpers

static UIWindow *DYXKeyWindow(void) {
    for (UIScene *sc in UIApplication.sharedApplication.connectedScenes) {
        if (![sc isKindOfClass:[UIWindowScene class]]) continue;
        for (UIWindow *w in ((UIWindowScene *)sc).windows) if (w.isKeyWindow) return w;
    }
    return UIApplication.sharedApplication.windows.firstObject;
}

static const void *kOrigT=&kOrigT;
static const void *kOrigA=&kOrigA;
static const void *kOrigH=&kOrigH;
static const void *kOurH=&kOurH;
static const void *kForceH=&kForceH;

static BOOL DYXIsVideo(UIView *v) {
    if (!v) return YES;
    if ([v isKindOfClass:[UIWindow class]]) return YES;
    NSString *c=NSStringFromClass(v.class);
    return [c isEqualToString:@"TTPlayerView"] ||
           [c isEqualToString:@"TTMetalViewVP"] ||
           [c isEqualToString:@"AWEFeedViewCell"] ||
           [c isEqualToString:@"AWEFeedTableView"] ||
           [c isEqualToString:@"AWEAwemePlayVideoPauseIcon"];
}

static BOOL DYXContainsVideo(UIView *v) {
    if (!v || v.subviews.count==0) return NO;
    NSMutableArray *st=[NSMutableArray arrayWithObject:v];
    NSInteger n=0;
    while (st.count>0 && n<120) {
        UIView *cur=st.lastObject; [st removeLastObject]; n++;
        NSString *c=NSStringFromClass(cur.class);
        if ([c isEqualToString:@"TTPlayerView"] || [c isEqualToString:@"TTMetalViewVP"] ||
            [c isEqualToString:@"AWEAwemePlayVideoPauseIcon"]) return YES;
        for (UIView *sub in cur.subviews) [st addObject:sub];
    }
    return NO;
}

static void DYXSetHiddenSafe(UIView *v, BOOL hide) {
    if (!v || DYXIsVideo(v)) return;
    if (hide && DYXContainsVideo(v)) return;
    UIWindow *win=DYXKeyWindow();
    if (hide && win && v.bounds.size.width>=win.bounds.size.width*0.75 &&
        v.bounds.size.height>=win.bounds.size.height*0.35) return;

    BOOL ours=[objc_getAssociatedObject(v,kOurH) boolValue];
    if (hide) {
        if (!ours) {
            objc_setAssociatedObject(v,kOrigH,@(v.hidden),OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(v,kOurH,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        objc_setAssociatedObject(v,kForceH,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        v.hidden=YES;
    } else {
        objc_setAssociatedObject(v,kForceH,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (ours) {
            NSNumber *o=objc_getAssociatedObject(v,kOrigH);
            v.hidden=o?o.boolValue:NO;
            objc_setAssociatedObject(v,kOurH,@NO,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
}

static void DYXApplyTransform(UIView *v, CGFloat tx, CGFloat ty, CGFloat scale, CGFloat alpha) {
    if (!v || DYXIsVideo(v) || DYXContainsVideo(v)) return;
    NSValue *ot=objc_getAssociatedObject(v,kOrigT);
    if (!ot) {
        ot=[NSValue valueWithCGAffineTransform:v.transform];
        objc_setAssociatedObject(v,kOrigT,ot,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSNumber *oa=objc_getAssociatedObject(v,kOrigA);
    if (!oa) {
        oa=@(v.alpha);
        objc_setAssociatedObject(v,kOrigA,oa,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (fabs(tx)<0.001 && fabs(ty)<0.001 && fabs(scale-1.0)<0.001 && fabs(alpha-1.0)<0.001) {
        v.transform=ot.CGAffineTransformValue;
        v.alpha=oa.doubleValue;
    } else {
        CGAffineTransform tr=CGAffineTransformMakeTranslation(tx,ty);
        tr=CGAffineTransformScale(tr,scale,scale);
        v.transform=tr;
        v.alpha=alpha;
    }
}

static void DYXApplyTag(UIView *v, DYXTag tag, CGFloat extraTy) {
    if (!v) return;
    DYXStore *st=[DYXStore shared];
    DYXApplyTransform(v,[st x:tag],[st y:tag]+extraTy,[st scale:tag],[st alpha:tag]);
}

static void DYXRestoreView(UIView *v) {
    if (!v || DYXIsVideo(v)) return;
    DYXSetHiddenSafe(v,NO);
    NSValue *ot=objc_getAssociatedObject(v,kOrigT);
    NSNumber *oa=objc_getAssociatedObject(v,kOrigA);
    v.transform=ot?ot.CGAffineTransformValue:CGAffineTransformIdentity;
    if (oa) v.alpha=oa.doubleValue;
}

static NSString *DYXText(UIView *v) {
    if (!v) return nil;
    if ([v isKindOfClass:[UILabel class]]) return ((UILabel *)v).text;
    if ([v isKindOfClass:[UIButton class]]) return ((UIButton *)v).titleLabel.text;
    if ([v respondsToSelector:@selector(text)]) {
        id t=nil; @try { t=[v valueForKey:@"text"]; } @catch (__unused NSException *e){}
        if ([t isKindOfClass:[NSString class]]) return t;
        if ([t isKindOfClass:[NSAttributedString class]]) return ((NSAttributedString *)t).string;
    }
    return nil;
}

static CGFloat DYXWinCY(UIView *v) {
    UIWindow *w=DYXKeyWindow();
    return w?[v convertPoint:v.center toView:w].y:v.center.y;
}

#pragma mark - Bottom Sheet

@interface DYXSheetVC : UIViewController <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, copy) NSString *sheetTitle;
@property (nonatomic, copy) NSString *sheetSubtitle;
@property (nonatomic, assign) NSInteger mode; // 0单选 1多选 2排序
@property (nonatomic, strong) NSArray *items;
@property (nonatomic, strong) NSArray *values;
@property (nonatomic, copy) void (^onSelect)(NSInteger idx);
@property (nonatomic, copy) void (^onToggle)(NSInteger idx, BOOL on);
@property (nonatomic, copy) void (^onOrder)(NSArray<NSNumber *> *ord);
@end

@implementation DYXSheetVC {
    UITableView *_tv;
    UIView *_card;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor=[UIColor colorWithWhite:0 alpha:0.35];
    [self.view addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(close)]];

    CGFloat h=(self.mode==2?430:(160+self.items.count*52));
    if (h>620) h=620;
    _card=[[UIView alloc] initWithFrame:CGRectMake(0,self.view.bounds.size.height-h,self.view.bounds.size.width,h)];
    _card.backgroundColor=[UIColor colorWithWhite:0.96 alpha:1];
    _card.layer.cornerRadius=24;
    _card.layer.maskedCorners=kCALayerMinXMinYCorner|kCALayerMaxXMinYCorner;
    _card.clipsToBounds=YES;
    [_card addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(noop)]];
    [self.view addSubview:_card];

    UIView *grab=[[UIView alloc] initWithFrame:CGRectMake(_card.bounds.size.width/2-18,8,36,4)];
    grab.backgroundColor=[UIColor colorWithWhite:0.7 alpha:1];
    grab.layer.cornerRadius=2;
    [_card addSubview:grab];

    UILabel *title=[[UILabel alloc] initWithFrame:CGRectMake(16,24,_card.bounds.size.width-32,24)];
    title.text=self.sheetTitle;
    title.textAlignment=NSTextAlignmentCenter;
    title.font=[UIFont boldSystemFontOfSize:17];
    title.textColor=[UIColor blackColor];
    [_card addSubview:title];

    CGFloat top=54;
    if (self.sheetSubtitle.length>0) {
        UILabel *sub=[[UILabel alloc] initWithFrame:CGRectMake(16,50,_card.bounds.size.width-32,18)];
        sub.text=self.sheetSubtitle;
        sub.textAlignment=NSTextAlignmentCenter;
        sub.font=[UIFont systemFontOfSize:12];
        sub.textColor=[UIColor grayColor];
        [_card addSubview:sub];
        top=72;
    }

    _tv=[[UITableView alloc] initWithFrame:CGRectMake(0,top,_card.bounds.size.width,h-top) style:UITableViewStylePlain];
    _tv.backgroundColor=[UIColor clearColor];
    _tv.separatorStyle=UITableViewCellSeparatorStyleNone;
    _tv.dataSource=self;
    _tv.delegate=self;
    _tv.rowHeight=52;
    [_card addSubview:_tv];
}
- (void)noop {}
- (void)close { [self dismissViewControllerAnimated:YES completion:nil]; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)sec {
    return self.mode==2 ? (self.items.count+1) : self.items.count;
}
- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:nil];
    cell.backgroundColor=[UIColor clearColor];
    cell.selectionStyle=UITableViewCellSelectionStyleNone;

    if (self.mode==2 && ip.row==self.items.count) {
        UIButton *done=[UIButton buttonWithType:UIButtonTypeSystem];
        done.frame=CGRectMake(16,6,self.view.bounds.size.width-32,40);
        done.backgroundColor=[UIColor colorWithWhite:0.08 alpha:1];
        done.layer.cornerRadius=12;
        [done setTitle:@"完成" forState:UIControlStateNormal];
        [done setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        done.titleLabel.font=[UIFont boldSystemFontOfSize:15];
        [done addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
        [cell.contentView addSubview:done];
        return cell;
    }

    UIView *bg=[[UIView alloc] initWithFrame:CGRectMake(14,4,self.view.bounds.size.width-28,44)];
    bg.backgroundColor=[UIColor colorWithWhite:0.92 alpha:1];
    bg.layer.cornerRadius=12;
    [cell.contentView addSubview:bg];

    UILabel *lab=[[UILabel alloc] initWithFrame:CGRectMake(16,0,bg.bounds.size.width-90,44)];
    lab.text=self.items[ip.row];
    lab.font=[UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    lab.textColor=[UIColor blackColor];
    [bg addSubview:lab];

    if (self.mode==0) {
        if (ip.row<(NSInteger)self.values.count && [self.values[ip.row] integerValue]==1) {
            UILabel *chk=[[UILabel alloc] initWithFrame:CGRectMake(bg.bounds.size.width-32,0,26,44)];
            chk.text=@"✓";
            chk.font=[UIFont boldSystemFontOfSize:18];
            chk.textColor=[UIColor blackColor];
            [bg addSubview:chk];
        }
        UIButton *hit=[UIButton buttonWithType:UIButtonTypeCustom];
        hit.frame=bg.bounds;
        hit.tag=ip.row;
        [hit addTarget:self action:@selector(selectRow:) forControlEvents:UIControlEventTouchUpInside];
        [bg addSubview:hit];
    } else if (self.mode==1) {
        UISwitch *sw=[[UISwitch alloc] initWithFrame:CGRectMake(bg.bounds.size.width-60,8,50,28)];
        sw.on=(ip.row<(NSInteger)self.values.count)?[self.values[ip.row] boolValue]:NO;
        sw.tag=ip.row;
        [sw addTarget:self action:@selector(toggleRow:) forControlEvents:UIControlEventValueChanged];
        [bg addSubview:sw];
    } else {
        UILabel *drag=[[UILabel alloc] initWithFrame:CGRectMake(bg.bounds.size.width-38,0,28,44)];
        drag.text=@"≡";
        drag.textColor=[UIColor grayColor];
        drag.font=[UIFont systemFontOfSize:20];
        [bg addSubview:drag];
    }
    return cell;
}
- (void)selectRow:(UIButton *)b { if (self.onSelect) self.onSelect(b.tag); [self close]; }
- (void)toggleRow:(UISwitch *)sw { if (self.onToggle) self.onToggle(sw.tag,sw.on); }
- (void)tableView:(UITableView *)tv didSelectRowAtIndexPath:(NSIndexPath *)ip {
    if (self.mode==2 && ip.row+1<self.items.count) {
        NSMutableArray *arr=[NSMutableArray arrayWithArray:self.items];
        [arr exchangeObjectAtIndex:ip.row withObjectAtIndex:ip.row+1];
        self.items=arr.copy;
        NSMutableArray *ord=[NSMutableArray array];
        for (NSString *t in self.items) {
            if ([t containsString:@"点赞"]) [ord addObject:@0];
            else if ([t containsString:@"评论"]) [ord addObject:@1];
            else if ([t containsString:@"收藏"]) [ord addObject:@2];
            else [ord addObject:@3];
        }
        if (self.onOrder) self.onOrder(ord.copy);
        [tv reloadData];
    }
}
@end

#pragma mark - Main Settings

@interface DYXMainSettingsVC : UITableViewController
@end

@implementation DYXMainSettingsVC
- (void)viewDidLoad {
    [super viewDidLoad];
    self.title=@"X 样式播放界面";
    self.tableView.backgroundColor=[UIColor colorWithWhite:0.92 alpha:1];
    self.tableView.separatorStyle=UITableViewCellSeparatorStyleNone;
    self.navigationItem.leftBarButtonItem=[[UIBarButtonItem alloc] initWithTitle:@"返回" style:UIBarButtonItemStyleDone target:self action:@selector(closeSelf)];
}
- (void)closeSelf { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)viewWillAppear:(BOOL)animated { [super viewWillAppear:animated]; [self.tableView reloadData]; }
- (NSInteger)tableView:(UITableView *)tv numberOfRowsInSection:(NSInteger)sec { return 9; }

- (UITableViewCell *)tableView:(UITableView *)tv cellForRowAtIndexPath:(NSIndexPath *)ip {
    UITableViewCell *cell=[[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:nil];
    cell.backgroundColor=[UIColor clearColor];
    cell.selectionStyle=UITableViewCellSelectionStyleNone;

    UIView *bg=[[UIView alloc] initWithFrame:CGRectMake(14,2,tv.bounds.size.width-28,50)];
    bg.backgroundColor=[UIColor whiteColor];
    bg.layer.cornerRadius=14;
    [cell.contentView addSubview:bg];

    UILabel *lab=[[UILabel alloc] initWithFrame:CGRectMake(44,0,bg.bounds.size.width-150,50)];
    lab.font=[UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    lab.textColor=[UIColor blackColor];
    [bg addSubview:lab];

    UILabel *ico=[[UILabel alloc] initWithFrame:CGRectMake(12,0,28,50)];
    ico.font=[UIFont systemFontOfSize:16];
    ico.textAlignment=NSTextAlignmentCenter;
    [bg addSubview:ico];

    DYXStore *st=[DYXStore shared];
    NSArray *liq=@[@"关闭",@"清透",@"标准",@"高斯"];
    NSArray *icon=@[@"原样",@"X 极简线框",@"Ins 经典样式",@"圆润填充风"];
    NSArray *cust=@[@"默认",@"反色",@"隐藏"];
    NSArray *aud=@[@"隐藏旋转音频",@"默认位置",@"左上",@"右上"];
    NSArray *ver=@[@"默认",@"隐藏",@"金色"];

    if (ip.row==0) {
        lab.text=@"启用 X 样式播放界面"; ico.text=@"🎧";
        UISwitch *sw=[[UISwitch alloc] initWithFrame:CGRectMake(bg.bounds.size.width-58,11,50,28)];
        sw.on=[st enabled];
        [sw addTarget:self action:@selector(swEnable:) forControlEvents:UIControlEventValueChanged];
        [bg addSubview:sw];
    } else if (ip.row==1) {
        lab.text=@"X 底部互动液态"; ico.text=@"💧";
        [self addValue:liq[MAX(0,MIN(3,[st liquidType]))] toBg:bg];
        [self addTap:bg row:ip.row];
    } else if (ip.row==2) {
        lab.text=@"X 底部互动图标"; ico.text=@"🖼";
        [self addValue:icon[MAX(0,MIN(3,[st iconStyle]))] toBg:bg];
        [self addTap:bg row:ip.row];
    } else if (ip.row==3) {
        lab.text=@"自定义底部互动图标"; ico.text=@"🖼";
        [self addValue:cust[MAX(0,MIN(2,[st customIcon]))] toBg:bg];
        [self addTap:bg row:ip.row];
    } else if (ip.row==4) {
        lab.text=@"X 底部互动排序"; ico.text=@"☰";
        [self addValue:@"拖动排序" toBg:bg];
        [self addTap:bg row:ip.row];
    } else if (ip.row==5) {
        lab.text=@"X 视频音频液态位置"; ico.text=@"🎙";
        [self addValue:aud[MAX(0,MIN(3,[st audioPos]))] toBg:bg];
        [self addTap:bg row:ip.row];
    } else if (ip.row==6) {
        lab.text=@"显示 X 使用 Ins 头像光圈"; ico.text=@"📷";
        UISwitch *sw=[[UISwitch alloc] initWithFrame:CGRectMake(bg.bounds.size.width-58,11,50,28)];
        sw.on=[st insRing];
        [sw addTarget:self action:@selector(swRing:) forControlEvents:UIControlEventValueChanged];
        [bg addSubview:sw];
    } else if (ip.row==7) {
        lab.text=@"自定义认证图标"; ico.text=@"✔";
        [self addValue:ver[MAX(0,MIN(2,[st verifyStyle]))] toBg:bg];
        [self addTap:bg row:ip.row];
    } else if (ip.row==8) {
        lab.text=@"底部互动隐藏"; ico.text=@"👁";
        [self addValue:@"单独开关" toBg:bg];
        [self addTap:bg row:ip.row];
    }
    return cell;
}

- (void)addValue:(NSString *)v toBg:(UIView *)bg {
    UILabel *val=[[UILabel alloc] initWithFrame:CGRectMake(bg.bounds.size.width-120,0,90,50)];
    val.text=v;
    val.textAlignment=NSTextAlignmentRight;
    val.font=[UIFont systemFontOfSize:13];
    val.textColor=[UIColor darkGrayColor];
    [bg addSubview:val];
    UILabel *arr=[[UILabel alloc] initWithFrame:CGRectMake(bg.bounds.size.width-28,0,20,50)];
    arr.text=@"›";
    arr.font=[UIFont systemFontOfSize:20];
    arr.textColor=[UIColor grayColor];
    [bg addSubview:arr];
}
- (void)addTap:(UIView *)bg row:(NSInteger)row {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeCustom];
    b.frame=bg.bounds; b.tag=row;
    [b addTarget:self action:@selector(tapRow:) forControlEvents:UIControlEventTouchUpInside];
    [bg addSubview:b];
}
- (void)swEnable:(UISwitch *)sw { [[DYXStore shared] setEnabled:sw.on]; }
- (void)swRing:(UISwitch *)sw { [[DYXStore shared] setInsRing:sw.on]; }

- (void)tapRow:(UIButton *)b {
    NSInteger row=b.tag;
    DYXStore *st=[DYXStore shared];
    DYXSheetVC *vc=[DYXSheetVC new];
    vc.modalPresentationStyle=UIModalPresentationOverFullScreen;
    if (row==1) {
        vc.sheetTitle=@"X 底部互动液态";
        vc.items=@[@"关闭",@"清透",@"标准",@"高斯"];
        vc.values=@[@([st liquidType]==0),@([st liquidType]==1),@([st liquidType]==2),@([st liquidType]==3)];
        vc.mode=0;
        vc.onSelect=^(NSInteger i){ [st setLiquidType:i]; };
    } else if (row==2) {
        vc.sheetTitle=@"X 底部互动图标";
        vc.items=@[@"原样",@"X 极简线框",@"Ins 经典样式",@"圆润填充风"];
        vc.values=@[@([st iconStyle]==0),@([st iconStyle]==1),@([st iconStyle]==2),@([st iconStyle]==3)];
        vc.mode=0;
        vc.onSelect=^(NSInteger i){ [st setIconStyle:i]; };
    } else if (row==3) {
        vc.sheetTitle=@"自定义底部互动图标";
        vc.items=@[@"默认",@"反色",@"隐藏"];
        vc.values=@[@([st customIcon]==0),@([st customIcon]==1),@([st customIcon]==2)];
        vc.mode=0;
        vc.onSelect=^(NSInteger i){ [st setCustomIcon:i]; };
    } else if (row==4) {
        vc.sheetTitle=@"X 底部互动排序";
        vc.sheetSubtitle=@"点击相邻项即可换位，实时排序";
        vc.items=@[@"点赞",@"评论",@"收藏",@"分享"];
        vc.mode=2;
        vc.onOrder=^(NSArray<NSNumber *> *ord){ [st setOrder:ord]; };
    } else if (row==5) {
        vc.sheetTitle=@"X 视频音频液态位置";
        vc.items=@[@"隐藏旋转音频",@"默认位置",@"左上",@"右上"];
        vc.values=@[@([st audioPos]==0),@([st audioPos]==1),@([st audioPos]==2),@([st audioPos]==3)];
        vc.mode=0;
        vc.onSelect=^(NSInteger i){ [st setAudioPos:i]; };
    } else if (row==7) {
        vc.sheetTitle=@"自定义认证图标";
        vc.items=@[@"默认",@"隐藏",@"金色"];
        vc.values=@[@([st verifyStyle]==0),@([st verifyStyle]==1),@([st verifyStyle]==2)];
        vc.mode=0;
        vc.onSelect=^(NSInteger i){ [st setVerifyStyle:i]; };
    } else if (row==8) {
        vc.sheetTitle=@"X 样式底部互动隐藏";
        vc.items=@[@"隐藏底部互动「评论」",@"隐藏底部互动「点赞」",@"隐藏底部互动「收藏」",@"隐藏底部互动「分享」"];
        vc.values=@[@([st hideComment]),@([st hideLike]),@([st hideFavorite]),@([st hideShare])];
        vc.mode=1;
        vc.onToggle=^(NSInteger i,BOOL on){
            if (i==0) [st setHideComment:on];
            else if (i==1) [st setHideLike:on];
            else if (i==2) [st setHideFavorite:on];
            else if (i==3) [st setHideShare:on];
        };
    } else return;

    [self presentViewController:vc animated:YES completion:nil];
}
@end

#pragma mark - Floating Panel

@interface DYXAdjustPanel : UIView {
    DYXTag _currentTag;
    UIScrollView *_tabScroll;
    NSMutableArray *_tabBtns;
    UISlider *_sx,*_sy,*_ss,*_sa;
    UILabel *_lx,*_ly,*_ls,*_la;
    CGPoint _lastCenter;
}
+ (instancetype)shared;
- (void)toggleVisible;
- (void)showOnTop;
@end

@implementation DYXAdjustPanel
+ (instancetype)shared {
    static DYXAdjustPanel *p; static dispatch_once_t once;
    dispatch_once(&once, ^{
        p=[[DYXAdjustPanel alloc] initWithFrame:CGRectMake(22,130,346,310)];
        p.hidden=YES;
    });
    return p;
}
- (NSArray<NSString *> *)tagTitles {
    return @[@"头像",@"昵称",@"认证蓝标",@"抖音号",@"时间属地",@"关注",@"简介",
             @"互动(无液态)",@"互动(有液态)",@"旋转音频",@"互动图标",@"进度条",@"作者整行"];
}
- (instancetype)initWithFrame:(CGRect)frame {
    if (self=[super initWithFrame:frame]) {
        self.backgroundColor=[UIColor colorWithWhite:0.22 alpha:0.88];
        self.layer.cornerRadius=26;
        self.layer.borderWidth=1;
        self.layer.borderColor=[UIColor colorWithWhite:1 alpha:0.18].CGColor;
        self.clipsToBounds=YES;
        _tabBtns=[NSMutableArray array];

        UIVisualEffectView *blur=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleDark]];
        blur.frame=self.bounds;
        blur.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
        [self addSubview:blur];

        UIView *grab=[[UIView alloc] initWithFrame:CGRectMake(frame.size.width/2-18,8,36,4)];
        grab.backgroundColor=[UIColor colorWithWhite:1 alpha:0.45];
        grab.layer.cornerRadius=2;
        [self addSubview:grab];

        UILabel *title=[[UILabel alloc] initWithFrame:CGRectMake(16,20,150,26)];
        title.text=@"X 样式控件调节";
        title.textColor=[UIColor whiteColor];
        title.font=[UIFont boldSystemFontOfSize:15];
        [self addSubview:title];

        [self addSubview:[self pill:CGRectMake(142,18,46,28) title:@"设置" action:@selector(openSettings)]];

        NSArray *tops=@[@"全重置",@"重置",@"完成"];
        CGFloat bx=frame.size.width-10;
        for (NSInteger i=tops.count-1;i>=0;i--) {
            CGFloat w=(i==2)?46:54;
            bx-=w;
            UIButton *b=[self pill:CGRectMake(bx,18,w,28) title:tops[i] action:@selector(topAction:)];
            b.tag=i;
            [self addSubview:b];
            bx-=6;
        }

        _tabScroll=[[UIScrollView alloc] initWithFrame:CGRectMake(10,54,frame.size.width-20,34)];
        _tabScroll.showsHorizontalScrollIndicator=NO;
        [self addSubview:_tabScroll];

        NSArray *titles=[self tagTitles];
        CGFloat tx=0;
        for (NSInteger i=0;i<(NSInteger)titles.count;i++) {
            UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
            CGFloat w=[titles[i] length]*13+22;
            b.frame=CGRectMake(tx,2,w,28);
            b.layer.cornerRadius=14;
            [b setTitle:titles[i] forState:UIControlStateNormal];
            b.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
            b.tag=i;
            [b addTarget:self action:@selector(tabTap:) forControlEvents:UIControlEventTouchUpInside];
            [_tabScroll addSubview:b];
            [_tabBtns addObject:b];
            tx+=w+6;
        }
        _tabScroll.contentSize=CGSizeMake(tx,34);

        CGFloat sy=94;
        _sx=[self addSliderAt:&sy title:@"左右偏移 X" min:-300 max:300 slot:0];
        _lx=[self viewWithTag:5001];
        _sy=[self addSliderAt:&sy title:@"上下偏移 Y" min:-300 max:300 slot:1];
        _ly=[self viewWithTag:5002];
        _ss=[self addSliderAt:&sy title:@"缩放比例" min:0.2 max:3.0 slot:2];
        _ls=[self viewWithTag:5003];
        _sa=[self addSliderAt:&sy title:@"透明度" min:0.0 max:1.0 slot:3];
        _la=[self viewWithTag:5004];

        [self addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(panSelf:)]];
        [self selectTag:DYXTagAvatar];
    }
    return self;
}
- (UIButton *)pill:(CGRect)frame title:(NSString *)title action:(SEL)action {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem];
    b.frame=frame;
    b.backgroundColor=[UIColor colorWithWhite:1 alpha:0.18];
    b.layer.cornerRadius=14;
    [b setTitle:title forState:UIControlStateNormal];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    b.titleLabel.font=[UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return b;
}
- (UISlider *)addSliderAt:(CGFloat *)y title:(NSString *)title min:(CGFloat)mn max:(CGFloat)mx slot:(NSInteger)slot {
    UILabel *lab=[[UILabel alloc] initWithFrame:CGRectMake(16,*y,140,18)];
    lab.text=title;
    lab.textColor=[UIColor colorWithWhite:1 alpha:0.88];
    lab.font=[UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [self addSubview:lab];

    UILabel *val=[[UILabel alloc] initWithFrame:CGRectMake(self.bounds.size.width-92,*y,76,18)];
    val.textAlignment=NSTextAlignmentRight;
    val.textColor=[UIColor whiteColor];
    val.font=[UIFont monospacedDigitSystemFontOfSize:12 weight:UIFontWeightMedium];
    val.tag=5001+slot;
    [self addSubview:val];

    UISlider *sl=[[UISlider alloc] initWithFrame:CGRectMake(16,*y+20,self.bounds.size.width-32,26)];
    sl.minimumValue=mn; sl.maximumValue=mx;
    sl.tag=6001+slot;
    [sl addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [self addSubview:sl];
    *y+=52;
    return sl;
}
- (void)sliderChanged:(UISlider *)sl {
    DYXStore *st=[DYXStore shared];
    if (sl==_sx) [st setX:sl.value tag:_currentTag];
    else if (sl==_sy) [st setY:sl.value tag:_currentTag];
    else if (sl==_ss) [st setScale:sl.value tag:_currentTag];
    else if (sl==_sa) [st setAlpha:sl.value tag:_currentTag];
    [self updateLabels];
}
- (void)updateLabels {
    _lx.text=[NSString stringWithFormat:@"%.0f pt",_sx.value];
    _ly.text=[NSString stringWithFormat:@"%.0f pt",_sy.value];
    _ls.text=[NSString stringWithFormat:@"%.0f%%",_ss.value*100];
    _la.text=[NSString stringWithFormat:@"%.0f%%",_sa.value*100];
}
- (void)selectTag:(DYXTag)t {
    _currentTag=t;
    for (UIButton *b in _tabBtns) {
        BOOL sel=(b.tag==t);
        b.backgroundColor=sel?[UIColor whiteColor]:[UIColor colorWithWhite:1 alpha:0.14];
        [b setTitleColor:(sel?[UIColor blackColor]:[UIColor whiteColor]) forState:UIControlStateNormal];
    }
    DYXStore *st=[DYXStore shared];
    _sx.value=[st x:t]; _sy.value=[st y:t];
    _ss.value=[st scale:t]; _sa.value=[st alpha:t];
    [self updateLabels];
}
- (void)tabTap:(UIButton *)b { [self selectTag:(DYXTag)b.tag]; }
- (void)topAction:(UIButton *)b {
    DYXStore *st=[DYXStore shared];
    if (b.tag==0) [st resetAll];
    else if (b.tag==1) [st resetTag:_currentTag];
    else if (b.tag==2) self.hidden=YES;
    [self selectTag:_currentTag];
}
- (void)openSettings {
    self.hidden=YES;
    UIWindow *w=DYXKeyWindow();
    UIViewController *top=w.rootViewController;
    while (top.presentedViewController) top=top.presentedViewController;
    if ([top isKindOfClass:[UINavigationController class]]) top=((UINavigationController *)top).topViewController;
    DYXMainSettingsVC *vc=[DYXMainSettingsVC new];
    UINavigationController *nav=[[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle=UIModalPresentationFormSheet;
    [top presentViewController:nav animated:YES completion:nil];
}
- (void)showOnTop {
    UIWindow *w=DYXKeyWindow();
    if (!w) return;
    if (self.superview!=w) [w addSubview:self];
    self.hidden=NO;
    [w bringSubviewToFront:self];
    [self selectTag:_currentTag];
}
- (void)toggleVisible {
    if (self.hidden) [self showOnTop];
    else self.hidden=YES;
}
- (void)panSelf:(UIPanGestureRecognizer *)pan {
    if (pan.state==UIGestureRecognizerStateBegan) _lastCenter=self.center;
    CGPoint tr=[pan translationInView:self.superview];
    self.center=CGPointMake(_lastCenter.x+tr.x,_lastCenter.y+tr.y);
}
@end

#pragma mark - Apply Engine

static void DYXApplyAllNow(void) {
    if (![NSThread isMainThread]) {
        dispatch_async(dispatch_get_main_queue(), ^{ DYXApplyAllNow(); });
        return;
    }
    DYXStore *st=[DYXStore shared];
    for (UIWindow *win in UIApplication.sharedApplication.windows) {
        if ([NSStringFromClass(win.class) hasPrefix:@"DYX"]) continue;
        NSMutableArray *stack=[NSMutableArray arrayWithObject:win];
        while (stack.count>0) {
            UIView *v=stack.lastObject; [stack removeLastObject];
            NSString *cls=NSStringFromClass(v.class);
            if (cls.length==0 || [cls hasPrefix:@"DYX"]) continue;
            if ([cls isEqualToString:@"TTPlayerView"] || [cls isEqualToString:@"TTMetalViewVP"]) continue;

            if (![st enabled]) {
                DYXRestoreView(v);
                for (UIView *sub in v.subviews) [stack addObject:sub];
                continue;
            }

            if ([cls isEqualToString:@"AWEPlayInteractionUserProfilePictureView"]) {
                DYXApplyTag(v,DYXTagAvatar,0);
                if ([st insRing]) {
                    v.layer.cornerRadius=v.bounds.size.width/2.0;
                    v.layer.masksToBounds=YES;
                    v.layer.borderWidth=2.5;
                    v.layer.borderColor=[UIColor colorWithRed:1 green:0.25 blue:0.55 alpha:1].CGColor;
                } else {
                    v.layer.borderWidth=0;
                }
            } else if ([cls isEqualToString:@"AWEPlayInteractionUserProfileContainerView"]) {
                DYXApplyTag(v,DYXTagAuthorRow,0);
                NSMutableArray *subs=[NSMutableArray arrayWithObject:v];
                BOOL nickDone=NO,idDone=NO,timeDone=NO,verDone=NO;
                while (subs.count>0) {
                    UIView *cur=subs.lastObject; [subs removeLastObject];
                    if (cur!=v) {
                        NSString *t=DYXText(cur);
                        NSString *cc=NSStringFromClass(cur.class);
                        if (t.length>0) {
                            if ([t containsString:@"关注"] || [cc containsString:@"Follow"]) {
                                DYXApplyTag(cur,DYXTagFollow,0);
                            } else if (!nickDone && t.length>=2 && ![t containsString:@"抖音号"] && ![t containsString:@"·"]) {
                                DYXApplyTag(cur,DYXTagNickname,0); nickDone=YES;
                            } else if (!idDone && ([t containsString:@"抖音号"] || [cc containsString:@"ShortID"])) {
                                DYXApplyTag(cur,DYXTagDouyinID,0); idDone=YES;
                            } else if (!timeDone && ([t containsString:@"·"] || [cc containsString:@"Time"] || [t containsString:@"IP"])) {
                                DYXApplyTag(cur,DYXTagTimeArea,0); timeDone=YES;
                            }
                        } else if (!verDone && ([cc containsString:@"Verify"] || [cc containsString:@"BlueV"] || [cc containsString:@"Cert"])) {
                            DYXSetHiddenSafe(cur,[st verifyStyle]==1);
                            if ([st verifyStyle]==2) cur.tintColor=[UIColor systemYellowColor];
                            DYXApplyTag(cur,DYXTagVerify,0); verDone=YES;
                        }
                    }
                    for (UIView *s in cur.subviews) [subs addObject:s];
                }
            } else if ([cls isEqualToString:@"AWEPlayInteractionDescriptionLabel"]) {
                DYXApplyTag(v,DYXTagDesc,0);
            } else if ([cls isEqualToString:@"AWEElementStackView"]) {
                // 只处理右侧4个互动按钮，绝不加背景灰块
                NSMutableArray *btns=[NSMutableArray array];
                NSMutableArray *qs=[NSMutableArray arrayWithObject:v];
                while (qs.count>0) {
                    UIView *cur=qs.lastObject; [qs removeLastObject];
                    if ([NSStringFromClass(cur.class) isEqualToString:@"AWEBaseElementView"]) [btns addObject:cur];
                    for (UIView *s in cur.subviews) [qs addObject:s];
                }
                NSArray *sorted=[btns sortedArrayUsingComparator:^NSComparisonResult(UIView *a, UIView *b){
                    CGFloat ya=DYXWinCY(a), yb=DYXWinCY(b);
                    return ya<yb?NSOrderedAscending:(ya>yb?NSOrderedDescending:NSOrderedSame);
                }];
                NSArray *ord=[st order];
                for (NSInteger i=0;i<MIN((NSInteger)sorted.count,4);i++) {
                    UIView *btn=sorted[i];
                    NSString *txt=nil;
                    NSMutableArray *q2=[NSMutableArray arrayWithObject:btn];
                    while (q2.count>0 && !txt) {
                        UIView *x=q2.lastObject; [q2 removeLastObject];
                        NSString *t=DYXText(x);
                        if (t.length>0) { txt=t; break; }
                        for (UIView *s in x.subviews) [q2 addObject:s];
                    }
                    NSInteger kind=i;
                    if (txt && [txt containsString:@"收藏"]) kind=2;
                    else if (txt && [txt containsString:@"分享"]) kind=3;
                    else if (txt && [txt containsString:@"评论"]) kind=1;
                    else if (txt && [txt containsString:@"赞"]) kind=0;

                    BOOL hide=NO;
                    if (kind==0) hide=[st hideLike];
                    else if (kind==1) hide=[st hideComment];
                    else if (kind==2) hide=[st hideFavorite];
                    else hide=[st hideShare];
                    DYXSetHiddenSafe(btn,hide);

                    NSInteger target=i;
                    for (NSInteger k=0;k<ord.count;k++) if ([ord[k] integerValue]==kind) { target=k; break; }
                    DYXApplyTag(btn,DYXTagIcons,(target-i)*58);
                }
            } else if ([cls isEqualToString:@"AWEPlayInteractionSingleSongMusicStyleView"] ||
                       [cls isEqualToString:@"AWEMusicCoverButton"]) {
                NSInteger pos=[st audioPos];
                DYXSetHiddenSafe(v, pos==0);
                if (pos==2) DYXApplyTag(v,DYXTagAudio,-120);
                else if (pos==3) DYXApplyTag(v,DYXTagAudio,-180);
                else DYXApplyTag(v,DYXTagAudio,0);
            } else if (([cls containsString:@"Progress"] || [cls containsString:@"Seek"] || [cls containsString:@"PlaySlider"]) &&
                       v.bounds.size.width>80 && v.bounds.size.height<60) {
                DYXApplyTag(v,DYXTagProgress,0);
            }

            for (UIView *sub in v.subviews) [stack addObject:sub];
        }
    }
}

static void DYXScheduleApply(void) {
    static BOOL scheduled=NO;
    if (scheduled) return;
    scheduled=YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.02*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        scheduled=NO;
        DYXApplyAllNow();
    });
}

#pragma mark - Gesture & Swizzles

static const void *kTwoFingerKey=&kTwoFingerKey;

@interface DYXGesture : NSObject <UIGestureRecognizerDelegate>
+ (instancetype)shared;
- (void)twoFinger:(UILongPressGestureRecognizer *)lp;
@end
@implementation DYXGesture
+ (instancetype)shared {
    static DYXGesture *g; static dispatch_once_t once;
    dispatch_once(&once, ^{ g=[DYXGesture new]; });
    return g;
}
- (BOOL)gestureRecognizer:(UIGestureRecognizer *)g shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)o { return YES; }
- (void)twoFinger:(UILongPressGestureRecognizer *)lp {
    if (lp.state==UIGestureRecognizerStateBegan) [[DYXAdjustPanel shared] toggleVisible];
}
@end

static void DYXInstallGestures(void) {
    dispatch_async(dispatch_get_main_queue(),^{
        for (UIWindow *w in UIApplication.sharedApplication.windows) {
            UILongPressGestureRecognizer *lp=objc_getAssociatedObject(w,kTwoFingerKey);
            if (!lp) {
                lp=[[UILongPressGestureRecognizer alloc] initWithTarget:[DYXGesture shared] action:@selector(twoFinger:)];
                lp.numberOfTouchesRequired=2;
                lp.minimumPressDuration=0.35;
                lp.cancelsTouchesInView=NO;
                lp.delegate=[DYXGesture shared];
                [w addGestureRecognizer:lp];
                objc_setAssociatedObject(w,kTwoFingerKey,lp,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            lp.enabled=YES;
        }
    });
}

static IMP gOrigWinAdd=NULL;
static IMP gOrigWinKey=NULL;
static void DYXHooked_winAdd(id self, SEL _cmd, UIView *sub) {
    if (gOrigWinAdd) ((void(*)(id,SEL,UIView *))gOrigWinAdd)(self,_cmd,sub);
    DYXInstallGestures();
}
static void DYXHooked_winKey(id self, SEL _cmd) {
    if (gOrigWinKey) ((void(*)(id,SEL))gOrigWinKey)(self,_cmd);
    DYXInstallGestures();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(0.5*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        DYXInstallGestures();
        DYXScheduleApply();
    });
}
static void DYXSwizzle(Class cls, SEL sel, IMP newImp, IMP *out) {
    if (!cls) return;
    Method m=class_getInstanceMethod(cls,sel);
    if (!m) return;
    *out=method_setImplementation(m,newImp);
}

__attribute__((constructor))
static void DYXInit(void) {
    @autoreleasepool {
        [[NSNotificationCenter defaultCenter] addObserverForName:kDYXChanged object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *n){
            DYXScheduleApply();
        }];
        Class win=objc_getClass("UIWindow");
        if (win) {
            DYXSwizzle(win,@selector(didAddSubview:),(IMP)DYXHooked_winAdd,&gOrigWinAdd);
            DYXSwizzle(win,@selector(makeKeyAndVisible),(IMP)DYXHooked_winKey,&gOrigWinKey);
        }
        DYXInstallGestures();
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(1.0*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
            DYXInstallGestures();
            DYXScheduleApply();
        });
    }
}
