// Tweak.xm
// 干净基线：已清空之前所有 X 样式 / 悬浮窗 / 手势 / 黑屏保护功能
// 后续只在这里逐步移植需要的模块

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

__attribute__((constructor))
static void DYXInit(void) {
    // 空基线：当前不注入任何界面或行为
}
