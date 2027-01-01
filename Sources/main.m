#import <AppKit/AppKit.h>
#import "SMCTemperature.h"
#import "RefreshPolicy.h"
#import "CPUActivity.h"
#import "PopoverController.h"
#import <sys/sysctl.h>

static NSString *thermalName(NSProcessInfoThermalState state) {
    switch (state) {
        case NSProcessInfoThermalStateNominal: return @"Nominal";
        case NSProcessInfoThermalStateFair: return @"Fair";
        case NSProcessInfoThermalStateSerious: return @"Serious";
        case NSProcessInfoThermalStateCritical: return @"Critical";
        default: return @"Unknown";
    }
}
static NSString *sensorLabel(NSString *key) {
    static BOOL isM3Max=NO;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        char brand[128]={0}; size_t size=sizeof(brand);
        if (sysctlbyname("machdep.cpu.brand_string",brand,&size,NULL,0)==0 && size<=sizeof(brand) && strcmp(brand,"Apple M3 Max")==0) isM3Max=YES;
    });
    if (!isM3Max) return @"Internal sensor";
    NSDictionary *groups=@{@"Tp05":@1,@"Tp0D":@2,@"Tp0L":@3};
    return groups[key] ? [NSString stringWithFormat:@"P-core group %@",groups[key]] : key;
}

@interface ThermoBar : NSObject <NSApplicationDelegate,NSPopoverDelegate>
@property(nonatomic,strong) NSStatusItem *status;
@property(nonatomic,strong) NSPopover *popover;
@property(nonatomic,strong) PopoverController *content;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic,strong) NSDateFormatter *clock;
@property(nonatomic) BOOL menuOpen;
@property(nonatomic) BOOL sleeping;
@property(nonatomic,strong) NSDictionary<NSString *,NSNumber *> *readings;
@property(nonatomic,strong) NSDate *lastRead;
@property(nonatomic) NSProcessInfoThermalState thermalState;
@property(nonatomic,strong) NSDictionary *cpuReadings;
@property(nonatomic,strong) NSDate *cpuSampleDate;
@property(nonatomic) BOOL samplingCPU;
- (void)refresh:(id)sender;
@end

@implementation ThermoBar
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    self.status=[NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    self.status.button.image=[NSImage imageWithSystemSymbolName:@"thermometer.medium" accessibilityDescription:@"Temperature"];
    self.status.button.imagePosition=NSImageLeft;
    self.status.button.toolTip=@"ThermoBar — internal sensor temperature";
    self.status.button.font=[NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightMedium];
    self.status.button.target=self; self.status.button.action=@selector(togglePopover:);
    self.content=[PopoverController new];
    self.popover=[NSPopover new]; self.popover.contentViewController=self.content;
    self.popover.contentSize=NSMakeSize(300,252); self.popover.behavior=NSPopoverBehaviorTransient; self.popover.delegate=self;
    __weak ThermoBar *weakSelf=self;
    self.content.onTabChanged=^(ThermoTab tab) { if(ShouldSampleCPU(weakSelf.menuOpen,tab)) { [weakSelf updateCPUMenu]; [weakSelf sampleContributors]; } };
    self.content.onRefresh=^{ [weakSelf refresh:nil]; if(ShouldSampleCPU(weakSelf.menuOpen,weakSelf.content.selectedTab)) [weakSelf sampleContributors]; };
    self.content.onQuit=^{ [weakSelf quit:nil]; };
    self.clock=[[NSDateFormatter alloc] init]; self.clock.dateStyle=NSDateFormatterNoStyle; self.clock.timeStyle=NSDateFormatterMediumStyle;
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(thermalChanged:) name:NSProcessInfoThermalStateDidChangeNotification object:nil];
    NSNotificationCenter *workspace=NSWorkspace.sharedWorkspace.notificationCenter;
    [workspace addObserver:self selector:@selector(didWake:) name:NSWorkspaceDidWakeNotification object:nil];
    [workspace addObserver:self selector:@selector(willSleep:) name:NSWorkspaceWillSleepNotification object:nil];
    [self refresh:nil];
}
- (void)scheduleNext {
    [self.timer invalidate]; self.timer=nil;
    if (self.sleeping) return;
    NSTimeInterval interval=RefreshInterval(self.thermalState,self.menuOpen);
    self.timer=[NSTimer timerWithTimeInterval:interval target:self selector:@selector(refresh:) userInfo:nil repeats:NO];
    self.timer.tolerance=MIN(interval * 0.2,5);
    [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
}
- (void)thermalChanged:(NSNotification *)note {
    if (NSThread.isMainThread) [self refresh:nil]; else [self performSelectorOnMainThread:@selector(refresh:) withObject:nil waitUntilDone:NO];
}
- (void)willSleep:(NSNotification *)note {
    if (!NSThread.isMainThread) { [self performSelectorOnMainThread:@selector(willSleep:) withObject:note waitUntilDone:NO]; return; }
    self.sleeping=YES; [self.timer invalidate]; self.timer=nil; CloseTemperatureSensors();
}
- (void)didWake:(NSNotification *)note {
    if (!NSThread.isMainThread) { [self performSelectorOnMainThread:@selector(didWake:) withObject:note waitUntilDone:NO]; return; }
    self.sleeping=NO; CloseTemperatureSensors(); [self refresh:nil];
}
- (void)togglePopover:(id)sender {
    if(self.popover.shown) { [self.popover performClose:sender]; return; }
    [self.content selectTab:ThermoTabOverview];
    self.menuOpen=YES;
    [self.popover showRelativeToRect:self.status.button.bounds ofView:self.status.button preferredEdge:NSRectEdgeMinY];
    [self refresh:nil];
}
- (void)updatePopover {
    NSNumber *high=HighestTemperature(self.readings);
    NSString *state=thermalName(self.thermalState);
    NSArray *labels=@[sensorLabel(@"Tp05"),sensorLabel(@"Tp0D"),sensorLabel(@"Tp0L")];
    NSString *sampled=[NSString stringWithFormat:@"Updated %@",[self.clock stringFromDate:self.lastRead]];
    [self.content showTemperature:high state:state readings:self.readings sensorLabels:labels sampled:sampled communityMapped:[labels[0] hasPrefix:@"P-core group"]];
}
- (void)refresh:(id)sender {
    if (self.sleeping) return;
    self.readings=ReadTemperatureSensors();
    self.lastRead=NSDate.date;
    NSNumber *high=HighestTemperature(self.readings);
    self.thermalState=NSProcessInfo.processInfo.thermalState;
    NSString *state=thermalName(self.thermalState);
    NSString *title=high ? [NSString stringWithFormat:@"%.0f°C",high.doubleValue] : [NSString stringWithFormat:@" %@",state];
    NSString *tooltip=[NSString stringWithFormat:@"ThermoBar • macOS thermal state: %@",state];
    if (![self.status.button.title isEqualToString:title]) self.status.button.title=title;
    if (![self.status.button.toolTip isEqualToString:tooltip]) self.status.button.toolTip=tooltip;
    // Never rebuild a closed menu on background timer events.
    if (self.menuOpen) [self updatePopover];
    [self scheduleNext];
}
- (void)updateCPUMenu {
    NSString *date=self.cpuSampleDate ? [self.clock stringFromDate:self.cpuSampleDate] : nil;
    [self.content showCPU:self.cpuReadings sampled:date sampling:self.samplingCPU];
}
- (void)sampleContributors {
    if (self.samplingCPU || !ShouldSampleCPU(self.menuOpen,self.content.selectedTab)) return;
    self.samplingCPU=YES; [self updateCPUMenu];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0), ^{
        NSDictionary *sample=SampleCPUActivity(2);
        dispatch_async(dispatch_get_main_queue(), ^{
            self.samplingCPU=NO; self.cpuSampleDate=NSDate.date; self.cpuReadings=sample;
            if (ShouldSampleCPU(self.menuOpen,self.content.selectedTab)) [self updateCPUMenu];
        });
    });
}
- (void)popoverDidClose:(NSNotification *)note { self.menuOpen=NO; [self.content stopAnimation]; [self scheduleNext]; }
- (void)quit:(id)sender { [NSApplication.sharedApplication terminate:nil]; }
- (void)applicationWillTerminate:(NSNotification *)note {
    [self.timer invalidate]; CloseTemperatureSensors();
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
}
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc==2 && strcmp(argv[1],"--cpu-snapshot")==0) {
            NSDictionary *snapshot=SampleCPUActivity(2);
            NSData *json=[NSJSONSerialization dataWithJSONObject:snapshot options:NSJSONWritingSortedKeys error:nil];
            if(!json)return 1; fwrite(json.bytes,1,json.length,stdout); puts(""); return 0;
        }
        if (argc==2 && strcmp(argv[1],"--snapshot")==0) {
            NSDictionary *readings=ReadTemperatureSensors();
            NSNumber *high=HighestTemperature(readings);
            NSDictionary *snapshot=@{@"sensors_celsius":readings,@"highest_celsius":high?:NSNull.null,@"thermal_state":thermalName(NSProcessInfo.processInfo.thermalState)};
            NSData *json=[NSJSONSerialization dataWithJSONObject:snapshot options:NSJSONWritingSortedKeys error:nil];
            CloseTemperatureSensors(); if(!json)return 1; fwrite(json.bytes,1,json.length,stdout); puts(""); return 0;
        }
        NSApplication *app=NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        ThermoBar *delegate=[ThermoBar new]; app.delegate=delegate;
        [app run];
    }
}
