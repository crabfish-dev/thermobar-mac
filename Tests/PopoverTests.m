#import <AppKit/AppKit.h>
#import "../Sources/PopoverController.h"
#define CHECK(c) do { if (!(c)) { fprintf(stderr,"Failed: %s at %d\n",#c,__LINE__); return 1; } count++; } while(0)
int main(void) {
 @autoreleasepool {
  [NSApplication sharedApplication];
  PopoverController *controller=[PopoverController new];
  NSView *root=controller.view;
  NSArray *panels=[controller valueForKey:@"panels"];
  int count=0;
  CHECK(root.frame.size.width==300 && root.frame.size.height==252);
  CHECK(controller.selectedTab==ThermoTabOverview && panels.count==3);
  CHECK(![panels[0] isHidden] && [panels[1] isHidden] && [panels[2] isHidden]);
  __block NSUInteger transitions=0;
  controller.onTabChanged=^(ThermoTab tab){ transitions++; };
  [controller showTemperature:@69.8 state:@"Nominal" readings:@{@"Tp05":@68.2,@"Tp0D":@69.8,@"Tp0L":@66.8} sensorLabels:@[@"P-core group 1",@"P-core group 2",@"P-core group 3"] sampled:@"Updated 08:00" communityMapped:YES];
  [controller selectTab:ThermoTabSensors];
  CHECK([panels[0] isHidden] && ![panels[1] isHidden] && [panels[2] isHidden] && transitions==1);
  NSArray *values=[controller valueForKey:@"sensorValues"];
  CHECK([[values[1] stringValue] isEqualToString:@"69.8°C"]);
  [controller selectTab:ThermoTabActivity];
  CHECK([panels[0] isHidden] && [panels[1] isHidden] && ![panels[2] isHidden] && transitions==2);
  [controller showCPU:@{@"processes":@[@{@"name":@"WindowServer",@"cpu_percent":@40.1}],@"matched":@5,@"visible":@8} sampled:@"08:00" sampling:NO];
  NSArray *processNames=[controller valueForKey:@"processNames"];
  CHECK([[processNames[0] stringValue] isEqualToString:@"WindowServer"]);
  CHECK([[processNames[1] stringValue] isEqualToString:@"—"]);
  [controller showCPU:nil sampled:nil sampling:YES];
  CHECK(![[controller valueForKey:@"resample"] isEnabled]);
  [controller selectTab:ThermoTabOverview];
  CHECK(![panels[0] isHidden] && [panels[1] isHidden] && [panels[2] isHidden] && transitions==3);
  // Verify all fixed controls fit within their parent content frames.
  for(NSView *panel in panels) for(NSView *child in panel.subviews) CHECK(NSContainsRect(panel.bounds,child.frame));
  printf("%d offscreen popover checks passed\n",count);
 }
}
