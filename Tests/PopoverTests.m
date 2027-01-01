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
  ThermometerView *thermometer=[controller valueForKey:@"thermometer"];
  NSTextField *reading=[thermometer valueForKey:@"reading"], *caption=[thermometer valueForKey:@"caption"], *detail=[thermometer valueForKey:@"detail"];
  CHECK(![controller respondsToSelector:NSSelectorFromString(@"previewPressed:")]);
  for(NSView *child in root.subviews) CHECK(![child isKindOfClass:NSPopUpButton.class]);
#if THERMOBAR_DEMO
  NSTextField *marker=[controller valueForKey:@"previewLabel"];
  NSArray *states=@[@"Nominal",@"Fair",@"Serious",@"Critical"]; NSArray *examples=@[@"65.0°C",@"82.0°C",@"95.0°C",@"102.0°C"];
  for(NSInteger index=1;index<=4;index++) {
      [controller selectPreview:index];
      CHECK(controller.previewIndex==index && !marker.hidden);
      CHECK([reading.stringValue isEqualToString:examples[index-1]]);
      CHECK(([detail.stringValue isEqualToString:[NSString stringWithFormat:@"Thermal state: %@",states[index-1]]]));
      CHECK([caption.stringValue containsString:@"Illustrative"]);
  }
  CHECK([marker.stringValue containsString:@"not live"] && [marker.stringValue containsString:@"not thresholds"]);
  [controller showTemperature:@60.1 state:@"Nominal" readings:@{@"Tp05":@60.1} sensorLabels:@[] sampled:@"Updated 08:01" communityMapped:NO];
  CHECK([reading.stringValue isEqualToString:@"102.0°C"] && controller.previewIndex==4);
  CHECK([[[controller valueForKey:@"sampleTime"] stringValue] isEqualToString:@"Updated 08:01"]);
  [controller selectPreview:0];
  CHECK(marker.hidden && [reading.stringValue isEqualToString:@"60.1°C"] && [detail.stringValue hasSuffix:@"Nominal"]);
  [controller selectPreview:3];
  [controller selectTab:ThermoTabSensors];
  CHECK(controller.previewIndex==0 && marker.hidden);
  [controller selectPreview:4]; CHECK(controller.previewIndex==0);
  [controller selectTab:ThermoTabOverview];
  CHECK([reading.stringValue isEqualToString:@"60.1°C"]);
  [controller selectPreview:4];
  [controller stopAnimation];
  CHECK(controller.previewIndex==0 && marker.hidden && [reading.stringValue isEqualToString:@"60.1°C"]);
  [controller selectPreview:9]; CHECK(controller.previewIndex==0);
#else
  CHECK(![controller respondsToSelector:NSSelectorFromString(@"selectPreview:")]);
  NSArray *states=@[@"Nominal",@"Fair",@"Serious",@"Critical"];
  for(NSString *state in states) {
      [controller showTemperature:@72.1 state:state readings:@{} sensorLabels:@[] sampled:@"Updated 08:00" communityMapped:NO];
      CHECK([reading.stringValue isEqualToString:@"72.1°C"]);
      CHECK([detail.stringValue hasSuffix:state]);
      CHECK([caption.stringValue isEqualToString:@"Highest internal sensor"]);
  }
#endif
  // Verify all fixed controls fit within their parent content frames.
  for(NSView *panel in panels) for(NSView *child in panel.subviews) CHECK(NSContainsRect(panel.bounds,child.frame));
  printf("%d offscreen popover checks passed\n",count);
 }
}
