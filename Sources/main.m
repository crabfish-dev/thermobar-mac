#import <AppKit/AppKit.h>
#import "SMCTemperature.h"

static NSString *thermalName(NSProcessInfoThermalState state) {
    switch (state) {
        case NSProcessInfoThermalStateNominal: return @"Nominal";
        case NSProcessInfoThermalStateFair: return @"Fair";
        case NSProcessInfoThermalStateSerious: return @"Serious";
        case NSProcessInfoThermalStateCritical: return @"Critical";
        default: return @"Unknown";
    }
}
@interface ThermoBar : NSObject <NSApplicationDelegate,NSMenuDelegate>
@property(nonatomic,strong) NSStatusItem *status;
@property(nonatomic,strong) NSMenu *menu;
@property(nonatomic,strong) NSTimer *timer;
@property(nonatomic,strong) NSDateFormatter *clock;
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
    [self refresh:nil];
    self.timer=[NSTimer timerWithTimeInterval:10 target:self selector:@selector(refresh:) userInfo:nil repeats:YES];
    self.timer.tolerance=2;
    [NSRunLoop.mainRunLoop addTimer:self.timer forMode:NSRunLoopCommonModes];
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(thermalChanged:) name:NSProcessInfoThermalStateDidChangeNotification object:nil];
    [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(thermalChanged:) name:NSWorkspaceDidWakeNotification object:nil];
}
- (void)thermalChanged:(NSNotification *)note {
    if (NSThread.isMainThread) [self refresh:nil]; else [self performSelectorOnMainThread:@selector(refresh:) withObject:nil waitUntilDone:NO];
}
- (void)addLine:(NSString *)title {
    NSMenuItem *item=[[NSMenuItem alloc] initWithTitle:title action:nil keyEquivalent:@""];
    item.enabled=NO; [self.menu addItem:item];
}
- (void)addAction:(NSString *)title selector:(SEL)selector key:(NSString *)key {
    NSMenuItem *item=[[NSMenuItem alloc] initWithTitle:title action:selector keyEquivalent:key];
    item.target=self; item.enabled=YES; [self.menu addItem:item];
}
- (void)refresh:(id)sender {
    NSDictionary *readings=ReadTemperatureSensors();
    NSNumber *high=HighestTemperature(readings);
    NSString *state=thermalName(NSProcessInfo.processInfo.thermalState);
    self.status.button.title=high ? [NSString stringWithFormat:@"%.0f°C",high.doubleValue] : [NSString stringWithFormat:@" %@",state];
    self.status.button.toolTip=[NSString stringWithFormat:@"ThermoBar • macOS thermal state: %@",state];
    [self.menu removeAllItems];
    [self addLine:@"ThermoBar"];
    [self addLine:high ? [NSString stringWithFormat:@"Internal temperature: %.1f°C",high.doubleValue] : @"Internal temperature unavailable"];
    [self addLine:high ? @"Hottest available reading of Tp05 / Tp0D / Tp0L" : @"Temperature sensor read not available on this Mac"];
    [self addLine:[NSString stringWithFormat:@"macOS thermal state: %@",state]];
    [self.menu addItem:NSMenuItem.separatorItem];
    for (NSString *key in [readings.allKeys sortedArrayUsingSelector:@selector(compare:)]) {
        [self addLine:[NSString stringWithFormat:@"%@: %.1f°C",key,[readings[key] doubleValue]]];
    }
    [self addLine:high ? @"Internal sensors; not a surface temperature" : @"Thermal state is still available"];
    [self addLine:[NSString stringWithFormat:@"Updated %@ · Every 10 sec",[self.clock stringFromDate:NSDate.date]]];
    [self.menu addItem:NSMenuItem.separatorItem];
    [self addAction:@"Refresh Now" selector:@selector(refresh:) key:@"r"];
    [self addAction:@"Quit ThermoBar" selector:@selector(quit:) key:@"q"];
}
- (void)menuWillOpen:(NSMenu *)menu { [self refresh:nil]; }
- (void)quit:(id)sender { [NSApplication.sharedApplication terminate:nil]; }
- (void)applicationWillTerminate:(NSNotification *)note {
    [self.timer invalidate];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    [NSWorkspace.sharedWorkspace.notificationCenter removeObserver:self];
}
@end

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc==2 && strcmp(argv[1],"--snapshot")==0) {
            NSDictionary *readings=ReadTemperatureSensors();
            NSNumber *high=HighestTemperature(readings);
            NSDictionary *snapshot=@{@"sensors_celsius":readings,@"highest_celsius":high?:NSNull.null,@"thermal_state":thermalName(NSProcessInfo.processInfo.thermalState)};
            NSData *json=[NSJSONSerialization dataWithJSONObject:snapshot options:NSJSONWritingSortedKeys error:nil];
            if(!json)return 1; fwrite(json.bytes,1,json.length,stdout); puts(""); return 0;
        }
        NSApplication *app=NSApplication.sharedApplication;
        [app setActivationPolicy:NSApplicationActivationPolicyAccessory];
        ThermoBar *delegate=[ThermoBar new]; app.delegate=delegate;
        [app run];
    }
}
