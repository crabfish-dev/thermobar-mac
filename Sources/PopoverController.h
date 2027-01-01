#import <AppKit/AppKit.h>
#import "ThermometerView.h"

typedef NS_ENUM(NSInteger, ThermoTab) { ThermoTabOverview=0, ThermoTabSensors=1, ThermoTabActivity=2 };
static inline BOOL ShouldSampleCPU(BOOL popoverOpen, ThermoTab tab) { return popoverOpen && tab==ThermoTabActivity; }

@interface PopoverController : NSViewController
@property(nonatomic,copy) void (^onTabChanged)(ThermoTab tab);
@property(nonatomic,copy) void (^onRefresh)(void);
@property(nonatomic,copy) void (^onQuit)(void);
@property(nonatomic,readonly) ThermoTab selectedTab;
#if THERMOBAR_DEMO
// Testing/capture only; never compiled into the installed release.
// 0 = live; 1–4 = illustrative Nominal, Fair, Serious, Critical.
@property(nonatomic,readonly) NSInteger previewIndex;
- (void)selectPreview:(NSInteger)index;
#endif
- (void)selectTab:(ThermoTab)tab;
- (void)showTemperature:(NSNumber *)high state:(NSString *)state readings:(NSDictionary<NSString *,NSNumber *> *)readings sensorLabels:(NSArray<NSString *> *)labels sampled:(NSString *)sampled communityMapped:(BOOL)mapped;
- (void)showCPU:(NSDictionary *)reading sampled:(NSString *)sampled sampling:(BOOL)sampling;
- (void)stopAnimation;
@end
