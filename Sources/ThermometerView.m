#import "ThermometerView.h"
#import <QuartzCore/QuartzCore.h>

@interface ThermometerView ()
@property(nonatomic,strong) NSView *tube;
@property(nonatomic,strong) CALayer *liquid;
@property(nonatomic,strong) NSTextField *reading;
@property(nonatomic,strong) NSTextField *caption;
@property(nonatomic,strong) NSTextField *detail;
@property(nonatomic,strong) NSView *bulb;
@property(nonatomic,strong,nullable) NSNumber *lastValue;
@end
@implementation ThermometerView
- (instancetype)initWithFrame:(NSRect)frame {
    if (!(self=[super initWithFrame:frame])) return nil;
    self.tube=[[NSView alloc] initWithFrame:NSMakeRect(15,20,16,96)]; self.tube.wantsLayer=YES;
    self.tube.layer.cornerRadius=8; self.tube.layer.masksToBounds=YES;
    self.tube.layer.backgroundColor=NSColor.tertiaryLabelColor.CGColor;
    self.liquid=[CALayer layer]; self.liquid.anchorPoint=CGPointMake(0.5,0);
    self.liquid.position=CGPointMake(8,0); self.liquid.bounds=CGRectMake(0,0,16,0);
    [self.tube.layer addSublayer:self.liquid]; [self addSubview:self.tube];
    self.bulb=[[NSView alloc] initWithFrame:NSMakeRect(9,9,28,28)]; self.bulb.wantsLayer=YES;
    self.bulb.layer.cornerRadius=14; [self addSubview:self.bulb];
    self.reading=[NSTextField labelWithString:@"—"];
    self.reading.font=[NSFont monospacedDigitSystemFontOfSize:39 weight:NSFontWeightSemibold];
    self.reading.frame=NSMakeRect(56,57,212,52); [self addSubview:self.reading];
    self.caption=[NSTextField labelWithString:@"Highest internal sensor"];
    self.caption.font=[NSFont systemFontOfSize:11 weight:NSFontWeightMedium]; self.caption.textColor=NSColor.secondaryLabelColor;
    self.caption.frame=NSMakeRect(56,40,212,15); [self addSubview:self.caption];
    self.detail=[NSTextField labelWithString:@"macOS thermal state: —"];
    self.detail.font=[NSFont systemFontOfSize:12 weight:NSFontWeightSemibold]; self.detail.textColor=NSColor.secondaryLabelColor;
    self.detail.frame=NSMakeRect(56,16,212,21); [self addSubview:self.detail];
    [self setAccessibilityRole:NSAccessibilityGroupRole];
    [self setAccessibilityLabel:@"Internal sensor temperature"];
    return self;
}
- (void)showTemperature:(NSNumber *)celsius thermalState:(NSString *)state animate:(BOOL)animate {
    // Color shows the reported OS state, not invented temperature alert thresholds.
    NSColor *color=[state isEqualToString:@"Critical"] ? NSColor.systemRedColor : [state isEqualToString:@"Serious"] ? NSColor.systemOrangeColor : [state isEqualToString:@"Fair"] ? NSColor.systemYellowColor : NSColor.systemTealColor;
    if (!celsius) color=NSColor.tertiaryLabelColor;
    CGFloat height=96*ThermometerLevel(celsius);
    CALayer *presentation=self.liquid.presentationLayer;
    CGFloat from=animate && self.lastValue ? (presentation ? presentation.bounds.size.height : self.liquid.bounds.size.height) : 0;
    BOOL changed=!celsius ? self.lastValue!=nil : ![self.lastValue isEqualToNumber:celsius];
    BOOL shouldAnimate=animate && celsius && changed && !NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
    [CATransaction begin]; [CATransaction setDisableActions:YES];
    self.liquid.backgroundColor=color.CGColor;
    self.bulb.layer.backgroundColor=color.CGColor; self.tube.layer.backgroundColor=NSColor.tertiaryLabelColor.CGColor;
    self.liquid.bounds=CGRectMake(0,0,16,height); [CATransaction commit];
    if (shouldAnimate) {
        CABasicAnimation *rise=[CABasicAnimation animationWithKeyPath:@"bounds.size.height"];
        rise.fromValue=@(from); rise.toValue=@(height); rise.duration=0.52;
        rise.timingFunction=[CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
        [self.liquid addAnimation:rise forKey:@"temperatureFill"];
    } else [self.liquid removeAllAnimations];
    self.lastValue=celsius;
    self.reading.stringValue=celsius ? [NSString stringWithFormat:@"%.1f°C",celsius.doubleValue] : @"—";
    self.detail.stringValue=[NSString stringWithFormat:@"Thermal state: %@",state]; self.detail.textColor=color;
    [self setAccessibilityValue:[NSString stringWithFormat:@"%@, %@",self.reading.stringValue,state]];
}
- (void)setIllustrative:(BOOL)illustrative {
    self.caption.stringValue=illustrative ? @"Illustrative internal temperature" : @"Highest internal sensor";
    [self setAccessibilityLabel:illustrative ? @"Preview, not live, illustrative temperature" : @"Internal sensor temperature"];
}
- (void)stopAnimating { [self.liquid removeAllAnimations]; self.lastValue=nil; }
@end
