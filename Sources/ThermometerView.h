#import <AppKit/AppKit.h>
NS_ASSUME_NONNULL_BEGIN
static inline CGFloat ThermometerLevel(NSNumber * _Nullable celsius) {
    return celsius ? MAX(0,MIN(1,celsius.doubleValue/100.0)) : 0;
}
@interface ThermometerView : NSView
- (void)showTemperature:(NSNumber * _Nullable)celsius thermalState:(NSString *)state animate:(BOOL)animate;
- (void)setIllustrative:(BOOL)illustrative;
- (void)stopAnimating;
@end
NS_ASSUME_NONNULL_END
