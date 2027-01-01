#import "PopoverController.h"

static NSTextField *Label(NSString *text, CGFloat size, NSFontWeight weight, NSColor *color, NSRect frame) {
    NSTextField *field=[NSTextField labelWithString:text?:@""];
    field.font=[NSFont systemFontOfSize:size weight:weight]; field.textColor=color;
    field.lineBreakMode=NSLineBreakByTruncatingTail; field.frame=frame; return field;
}
static NSButton *TextButton(NSString *text, id target, SEL action, NSRect frame) {
    NSButton *button=[NSButton buttonWithTitle:text target:target action:action];
    button.bezelStyle=NSBezelStyleInline; button.font=[NSFont systemFontOfSize:11 weight:NSFontWeightMedium]; button.frame=frame; return button;
}
static NSView *Separator(NSRect frame) {
    NSBox *separator=[[NSBox alloc] initWithFrame:frame]; separator.boxType=NSBoxSeparator; return separator;
}
@interface PopoverController ()
@property(nonatomic,strong) NSSegmentedControl *tabs;
@property(nonatomic,strong) NSArray<NSView *> *panels;
@property(nonatomic,strong) ThermometerView *thermometer;
@property(nonatomic,strong) NSPopUpButton *previewPicker;
@property(nonatomic,strong) NSTextField *previewLabel;
@property(nonatomic) NSInteger previewIndex;
@property(nonatomic,strong) NSArray<NSTextField *> *sensorNames;
@property(nonatomic,strong) NSArray<NSTextField *> *sensorValues;
@property(nonatomic,strong) NSArray<NSTextField *> *sensorKeys;
@property(nonatomic,strong) NSTextField *sensorNote;
@property(nonatomic,strong) NSArray<NSTextField *> *processNames;
@property(nonatomic,strong) NSArray<NSTextField *> *processValues;
@property(nonatomic,strong) NSTextField *activityStatus;
@property(nonatomic,strong) NSTextField *sampleTime;
@property(nonatomic,strong) NSButton *resample;
@property(nonatomic) ThermoTab selectedTab;
@property(nonatomic,strong) NSNumber *high;
@property(nonatomic,copy) NSString *state;
@end
@implementation PopoverController
- (void)loadView {
    self.view=[[NSView alloc] initWithFrame:NSMakeRect(0,0,300,252)];
    NSColor *primary=NSColor.labelColor, *secondary=NSColor.secondaryLabelColor;
    NSTextField *title=Label(@"ThermoBar",13,NSFontWeightSemibold,primary,NSMakeRect(16,221,90,19));
    [self.view addSubview:title];
    self.previewPicker=[[NSPopUpButton alloc] initWithFrame:NSMakeRect(111,219,128,22) pullsDown:NO];
    self.previewPicker.bezelStyle=NSBezelStyleRounded;
    self.previewPicker.font=[NSFont systemFontOfSize:11 weight:NSFontWeightMedium];
    [self.previewPicker addItemsWithTitles:@[@"Preview states…",@"Nominal preview",@"Fair preview",@"Serious preview",@"Critical preview"]];
    self.previewPicker.target=self; self.previewPicker.action=@selector(previewPressed:);
    [self.previewPicker setAccessibilityLabel:@"Preview thermal state; choose Return to live to exit preview"];
    self.previewPicker.toolTip=@"Illustrate thermal-state animations without heating your Mac. Select Return to live to exit preview.";
    [self.view addSubview:self.previewPicker];
    NSButton *quit=TextButton(@"Quit",self,@selector(quit:),NSMakeRect(242,219,42,22));
    [quit setAccessibilityLabel:@"Quit ThermoBar"]; [self.view addSubview:quit];
    self.tabs=[NSSegmentedControl segmentedControlWithLabels:@[@"Overview",@"Sensors",@"Activity"] trackingMode:NSSegmentSwitchTrackingSelectOne target:self action:@selector(tabPressed:)];
    self.tabs.segmentStyle=NSSegmentStyleRounded; self.tabs.selectedSegment=0;
    self.tabs.frame=NSMakeRect(16,186,268,26); [self.tabs setAccessibilityLabel:@"ThermoBar sections"]; [self.view addSubview:self.tabs];
    NSRect panelFrame=NSMakeRect(16,37,268,139);
    NSView *overview=[[NSView alloc] initWithFrame:panelFrame];
    self.thermometer=[[ThermometerView alloc] initWithFrame:NSMakeRect(0,0,268,120)]; [overview addSubview:self.thermometer];
    self.previewLabel=Label(@"Preview • not live · illustrative, not thresholds",10,NSFontWeightSemibold,secondary,NSMakeRect(0,122,268,15));
    self.previewLabel.hidden=YES; [overview addSubview:self.previewLabel];
    NSView *sensors=[[NSView alloc] initWithFrame:panelFrame];
    [sensors addSubview:Label(@"Internal sensors",12,NSFontWeightSemibold,primary,NSMakeRect(0,121,268,16))];
    NSMutableArray *names=[NSMutableArray array], *values=[NSMutableArray array], *keys=[NSMutableArray array];
    for (NSUInteger i=0;i<3;i++) {
        CGFloat y=99-i*30;
        NSTextField *name=Label(@"Sensor",12,NSFontWeightMedium,primary,NSMakeRect(0,y,184,16)); [sensors addSubview:name]; [names addObject:name];
        NSTextField *key=Label(@"—",10,NSFontWeightRegular,secondary,NSMakeRect(0,y-12,155,12)); [sensors addSubview:key]; [keys addObject:key];
        NSTextField *value=Label(@"—",14,NSFontWeightMedium,primary,NSMakeRect(180,y-4,88,20)); value.alignment=NSTextAlignmentRight; value.font=[NSFont monospacedDigitSystemFontOfSize:14 weight:NSFontWeightMedium]; [sensors addSubview:value]; [values addObject:value];
    }
    self.sensorNames=names; self.sensorValues=values; self.sensorKeys=keys;
    self.sensorNote=Label(@"Sampled internal sensors, not chassis temperature.",10,NSFontWeightRegular,secondary,NSMakeRect(0,3,268,14)); [sensors addSubview:self.sensorNote];
    NSView *activity=[[NSView alloc] initWithFrame:panelFrame];
    [activity addSubview:Label(@"Top CPU activity",12,NSFontWeightSemibold,primary,NSMakeRect(0,121,176,16))];
    self.resample=TextButton(@"Resample",self,@selector(refresh:),NSMakeRect(188,117,80,22)); [activity addSubview:self.resample];
    NSMutableArray *processes=[NSMutableArray array], *percentages=[NSMutableArray array];
    for (NSUInteger i=0;i<3;i++) {
        CGFloat y=92-i*24;
        NSTextField *name=Label(@"—",12,NSFontWeightMedium,primary,NSMakeRect(0,y,184,18)); [processes addObject:name]; [activity addSubview:name];
        NSTextField *value=Label(@"—",13,NSFontWeightMedium,primary,NSMakeRect(188,y,80,18)); value.font=[NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightMedium]; value.alignment=NSTextAlignmentRight; [percentages addObject:value]; [activity addSubview:value];
    }
    self.processNames=processes; self.processValues=percentages;
    self.activityStatus=Label(@"Select Activity to sample",10,NSFontWeightRegular,secondary,NSMakeRect(0,17,268,13)); [activity addSubview:self.activityStatus];
    [activity addSubview:Label(@"CPU activity only, not exact heat or GPU use.",10,NSFontWeightRegular,secondary,NSMakeRect(0,2,268,13))];
    self.panels=@[overview,sensors,activity];
    for(NSView *panel in self.panels) [self.view addSubview:panel];
    [self.view addSubview:Separator(NSMakeRect(16,31,268,1))];
    self.sampleTime=Label(@"—",10,NSFontWeightRegular,secondary,NSMakeRect(16,9,222,15)); [self.view addSubview:self.sampleTime];
    NSButton *refresh=TextButton(@"Refresh",self,@selector(refresh:),NSMakeRect(229,5,55,22)); [refresh setAccessibilityLabel:@"Refresh readings"]; [self.view addSubview:refresh];
    [self selectTab:ThermoTabOverview];
}
- (void)selectTab:(ThermoTab)tab {
    if(tab<ThermoTabOverview || tab>ThermoTabActivity) return;
    self.selectedTab=tab;
    self.tabs.selectedSegment=tab;
    for(NSUInteger i=0;i<self.panels.count;i++) self.panels[i].hidden=(i!=(NSUInteger)tab);
    if(tab!=ThermoTabOverview) { [self selectPreview:0]; [self.thermometer stopAnimating]; }
    self.previewPicker.hidden=(tab!=ThermoTabOverview);
    if(tab==ThermoTabOverview && self.state) [self showOverviewTemperature];
    if(self.onTabChanged) self.onTabChanged(tab);
}
- (void)previewPressed:(NSPopUpButton *)sender { [self selectPreview:sender.indexOfSelectedItem]; }
- (void)selectPreview:(NSInteger)index {
    if(index<0 || index>4 || (index!=0 && self.selectedTab!=ThermoTabOverview)) return;
    self.previewIndex=index;
    [self.previewPicker itemAtIndex:0].title=index==0 ? @"Preview states…" : @"Return to live";
    [self.previewPicker selectItemAtIndex:index];
    self.previewLabel.hidden=(index==0);
    if(self.selectedTab==ThermoTabOverview) [self showOverviewTemperature];
}
- (void)showOverviewTemperature {
    if(self.previewIndex>0) {
        NSArray *temperatures=@[@65,@82,@95,@102];
        NSArray *states=@[@"Nominal",@"Fair",@"Serious",@"Critical"];
        NSUInteger index=(NSUInteger)self.previewIndex-1;
        [self.thermometer setIllustrative:YES];
        [self.thermometer showTemperature:temperatures[index] thermalState:states[index] animate:YES];
    } else {
        [self.thermometer setIllustrative:NO];
        [self.thermometer showTemperature:self.high thermalState:self.state?:@"Unknown" animate:YES];
    }
}
- (void)tabPressed:(NSSegmentedControl *)sender { [self selectTab:(ThermoTab)sender.selectedSegment]; }
- (void)quit:(id)sender { if(self.onQuit) self.onQuit(); }
- (void)refresh:(id)sender { if(self.onRefresh) self.onRefresh(); }
- (void)showTemperature:(NSNumber *)high state:(NSString *)state readings:(NSDictionary<NSString *,NSNumber *> *)readings sensorLabels:(NSArray<NSString *> *)labels sampled:(NSString *)sampled communityMapped:(BOOL)mapped {
    self.high=high; self.state=state; self.sampleTime.stringValue=sampled?:@"—";
    if(self.selectedTab==ThermoTabOverview && self.previewIndex==0) [self showOverviewTemperature];
    NSArray *keys=@[@"Tp05",@"Tp0D",@"Tp0L"];
    for(NSUInteger i=0;i<keys.count;i++) {
        NSString *key=keys[i]; NSNumber *reading=readings[key];
        self.sensorNames[i].stringValue=i<labels.count ? labels[i] : @"Internal sensor";
        self.sensorKeys[i].stringValue=key;
        self.sensorValues[i].stringValue=reading ? [NSString stringWithFormat:@"%.1f°C",reading.doubleValue] : @"Unavailable";
    }
    self.sensorNote.stringValue=mapped ? @"Community sensor mapping · not chassis temperature" : @"Internal sensors · physical locations undocumented";
}
- (void)showCPU:(NSDictionary *)reading sampled:(NSString *)sampled sampling:(BOOL)sampling {
    NSArray *rows=reading[@"processes"];
    for(NSUInteger i=0;i<3;i++) {
        NSDictionary *row= i<rows.count ? rows[i] : nil;
        NSString *name=row[@"name"];
        self.processNames[i].stringValue=name?:@"—";
        self.processNames[i].toolTip=name;
        self.processValues[i].stringValue=row ? [NSString stringWithFormat:@"%.1f%%",[row[@"cpu_percent"] doubleValue]] : @"—";
    }
    self.resample.enabled=!sampling;
    self.activityStatus.stringValue=sampling ? @"Sampling for 2 seconds…" : reading ? [NSString stringWithFormat:@"%@ · %@/%@ readable",sampled?:@"",reading[@"matched"],reading[@"visible"]] : @"No sample yet";
    self.activityStatus.toolTip=@"100% equals one fully used CPU core. Inaccessible processes are omitted.";
}
- (void)stopAnimation { [self selectPreview:0]; [self.thermometer stopAnimating]; }
@end
