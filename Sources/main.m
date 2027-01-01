#import <AppKit/AppKit.h>
#import "SMCTemperature.h"
#import "RefreshPolicy.h"
#import "CPUActivity.h"
#import "ThermometerView.h"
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
    if (!isM3Max) return key;
    NSDictionary *groups=@{@"Tp05":@1,@"Tp0D":@2,@"Tp0L":@3};
    return groups[key] ? [NSString stringWithFormat:@"P-core group %@ (%@)",groups[key],key] : key;
}

@interface ThermoBar : NSObject <NSApplicationDelegate,NSMenuDelegate>
@property(nonatomic,strong) NSStatusItem *status;
@property(nonatomic,strong) NSMenu *menu;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic,strong) NSDateFormatter *clock;
@property(nonatomic) BOOL menuOpen;
@property(nonatomic) BOOL sleeping;
@property(nonatomic,strong) NSDictionary<NSString *,NSNumber *> *readings;
@property(nonatomic,strong) NSDate *lastRead;
@property(nonatomic) NSProcessInfoThermalState thermalState;
@property(nonatomic,strong) NSArray<NSMenuItem *> *sensorItems;
@property(nonatomic,strong) NSArray<NSMenuItem *> *cpuItems;
@property(nonatomic,strong) NSDictionary *cpuReadings;
@property(nonatomic,strong) NSDate *cpuSampleDate;
@property(nonatomic) BOOL samplingCPU;
@property(nonatomic,strong) ThermometerView *thermometer;
- (void)refresh:(id)sender;
@end

@implementation ThermoBar
- (void)applicationDidFinishLaunching:(NSNotification *)note {
    self.status=[NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    self.status.button.image=[NSImage imageWithSystemSymbolName:@"thermometer.medium" accessibilityDescription:@"Temperature"];
    self.status.button.imagePosition=NSImageLeft;
    self.status.button.toolTip=@"ThermoBar — internal sensor temperature";
    self.status.button.font=[NSFont monospacedDigitSystemFontOfSize:12 weight:NSFontWeightMedium];
    self.menu=[[NSMenu alloc] initWithTitle:@"ThermoBar"]; self.menu.autoenablesItems=NO; self.menu.delegate=self;
    self.status.menu=self.menu;
    self.clock=[[NSDateFormatter alloc] init]; self.clock.dateStyle=NSDateFormatterNoStyle; self.clock.timeStyle=NSDateFormatterMediumStyle;
    [self buildMenu];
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
- (NSMenuItem *)addLine:(NSString *)title {
    NSMenuItem *item=[[NSMenuItem alloc] initWithTitle:title action:nil keyEquivalent:@""];
    item.enabled=NO; [self.menu addItem:item]; return item;
}
- (void)addAction:(NSString *)title selector:(SEL)selector key:(NSString *)key {
    NSMenuItem *item=[[NSMenuItem alloc] initWithTitle:title action:selector keyEquivalent:key];
    item.target=self; item.enabled=YES; [self.menu addItem:item];
}
- (void)buildMenu {
    NSMenuItem *thermometerItem=[[NSMenuItem alloc] initWithTitle:@"Temperature" action:nil keyEquivalent:@""];
    self.thermometer=[[ThermometerView alloc] initWithFrame:NSMakeRect(0,0,286,88)];
    thermometerItem.view=self.thermometer; thermometerItem.enabled=YES;
    [self.menu addItem:thermometerItem];
    NSMutableArray<NSMenuItem *> *items=[NSMutableArray array];
    for (NSUInteger i=0;i<4;i++) [items addObject:[self addLine:@"…"]];
    [self.menu addItem:NSMenuItem.separatorItem];
    for (NSUInteger i=0;i<3;i++) [items addObject:[self addLine:@"…"]];
    [self addLine:@"Internal sensors; not a surface temperature"];
    [items addObject:[self addLine:@"…"]];
    self.sensorItems=items;
    [self.menu addItem:NSMenuItem.separatorItem];
    NSMutableArray *cpu=[NSMutableArray array];
    [cpu addObject:[self addLine:@"Likely CPU contributors (recent activity)"]];
    for (NSUInteger i=0;i<3;i++) [cpu addObject:[self addLine:@"—"]];
    [cpu addObject:[self addLine:@"Not direct heat or GPU attribution"]];
    [cpu addObject:[self addLine:@"Sampled only while menu is open"]];
    self.cpuItems=cpu;
    [self.menu addItem:NSMenuItem.separatorItem];
    [self addAction:@"Refresh Now" selector:@selector(refresh:) key:@"r"];
    [self addAction:@"Quit ThermoBar" selector:@selector(quit:) key:@"q"];
}
- (void)updateMenu {
    NSNumber *high=HighestTemperature(self.readings);
    NSString *state=thermalName(self.thermalState);
    [self.thermometer showTemperature:high thermalState:state animate:YES];
    self.sensorItems[0].title=high ? [NSString stringWithFormat:@"Internal temperature: %.1f°C",high.doubleValue] : @"Internal temperature unavailable";
    self.sensorItems[1].title=high ? @"Hottest available reading of Tp05 / Tp0D / Tp0L" : @"Temperature sensor read not available on this Mac";
    self.sensorItems[2].title=[NSString stringWithFormat:@"macOS thermal state: %@",state];
    self.sensorItems[3].title=@"Group names use the community M3 Max mapping";
    self.sensorItems[3].hidden=![sensorLabel(@"Tp05") hasPrefix:@"P-core group"];
    NSArray *keys=@[@"Tp05",@"Tp0D",@"Tp0L"];
    for (NSUInteger i=0;i<keys.count;i++) {
        NSString *key=keys[i]; NSNumber *reading=self.readings[key];
        self.sensorItems[4+i].title=reading ? [NSString stringWithFormat:@"%@: %.1f°C",sensorLabel(key),reading.doubleValue] : [NSString stringWithFormat:@"%@: unavailable",sensorLabel(key)];
    }
    NSTimeInterval background=RefreshInterval(self.thermalState,NO);
    self.sensorItems[7].title=[NSString stringWithFormat:@"Sampled %@ · Background %.0f sec",[self.clock stringFromDate:self.lastRead],background];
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
    if (self.menuOpen) [self updateMenu];
    [self scheduleNext];
}
- (void)updateCPUMenu {
    NSString *date=self.cpuSampleDate ? [self.clock stringFromDate:self.cpuSampleDate] : nil;
    self.cpuItems[0].title=self.samplingCPU ? @"Likely CPU contributors (sampling 2 sec…)" : @"Likely CPU contributors (recent activity)";
    NSArray *rows=self.cpuReadings[@"processes"];
    for (NSUInteger i=0;i<3;i++) {
        if (i<rows.count) {
            NSDictionary *row=rows[i]; self.cpuItems[i+1].title=[NSString stringWithFormat:@"%@ · %.1f%% CPU",row[@"name"],[row[@"cpu_percent"] doubleValue]];
        } else self.cpuItems[i+1].title=self.samplingCPU ? @"—" : @"No additional activity sampled";
    }
    if (date) self.cpuItems[5].title=[NSString stringWithFormat:@"%@ · %@/%@ processes readable/matched",date,self.cpuReadings[@"matched"],self.cpuReadings[@"visible"]];
    else self.cpuItems[5].title=@"Sampled only while menu is open";
}
- (void)sampleContributors {
    if (self.samplingCPU) return;
    self.samplingCPU=YES; [self updateCPUMenu];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY,0), ^{
        NSDictionary *sample=SampleCPUActivity(2);
        dispatch_async(dispatch_get_main_queue(), ^{
            self.samplingCPU=NO; self.cpuSampleDate=NSDate.date; self.cpuReadings=sample;
            if (self.menuOpen) [self updateCPUMenu];
        });
    });
}
- (void)menuWillOpen:(NSMenu *)menu { self.menuOpen=YES; [self refresh:nil]; [self sampleContributors]; }
- (void)menuDidClose:(NSMenu *)menu { self.menuOpen=NO; [self.thermometer stopAnimating]; [self scheduleNext]; }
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
