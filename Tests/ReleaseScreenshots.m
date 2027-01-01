#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#import "../Sources/PopoverController.h"

// Draw the actual popover/controller into a deterministic Retina bitmap without
// screen capture, actual system state changes, process sampling, or private data.
static BOOL Capture(PopoverController *controller, NSString *directory, NSString *name) {
    NSView *root=controller.view;
    NSRect content=root.bounds;
    CGFloat scale=2, padding=16, caption=28;
    NSSize size=NSMakeSize(content.size.width+2*padding,content.size.height+2*padding+caption);
    NSBitmapImageRep *bitmap=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:(NSInteger)(size.width*scale) pixelsHigh:(NSInteger)(size.height*scale) bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    bitmap.size=size;
    NSGraphicsContext *context=[NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
    [NSGraphicsContext saveGraphicsState]; [NSGraphicsContext setCurrentContext:context];
    [[NSColor colorWithSRGBRed:0.88 green:0.90 blue:0.93 alpha:1] setFill]; NSRectFill(NSMakeRect(0,0,size.width,size.height));
    NSRect panel=NSMakeRect(padding,padding+caption,content.size.width,content.size.height);
    [[NSColor colorWithSRGBRed:0.98 green:0.98 blue:0.99 alpha:1] setFill]; [[NSBezierPath bezierPathWithRoundedRect:panel xRadius:12 yRadius:12] fill];
    [NSGraphicsContext saveGraphicsState];
    NSAffineTransform *transform=[NSAffineTransform transform]; [transform translateXBy:panel.origin.x yBy:panel.origin.y]; [transform concat];
    [root layoutSubtreeIfNeeded]; [root displayIfNeeded];
    [CATransaction flush];
    [root displayRectIgnoringOpacity:root.bounds inContext:context];
    [NSGraphicsContext restoreGraphicsState];
    NSDictionary *attrs=@{NSFontAttributeName:[NSFont systemFontOfSize:11 weight:NSFontWeightMedium],NSForegroundColorAttributeName:[NSColor colorWithSRGBRed:0.21 green:0.26 blue:0.32 alpha:1]};
    NSString *label=@"Demo sample data • not live readings";
    NSSize labelSize=[label sizeWithAttributes:attrs];
    [label drawAtPoint:NSMakePoint((size.width-labelSize.width)/2,padding+4) withAttributes:attrs];
    [NSGraphicsContext restoreGraphicsState];
    NSData *png=[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    return [png writeToFile:[directory stringByAppendingPathComponent:[name stringByAppendingString:@".png"]] atomically:YES];
}
// Contact sheet uses the exact exported popover captures, no additional UI.
static BOOL ContactSheet(NSString *directory) {
    NSArray *names=@[@"nominal",@"fair",@"serious",@"critical",@"sensors",@"activity"];
    CGFloat width=664,height=624, gap=20;
    NSSize size=NSMakeSize(3*width+4*gap, 2*height+3*gap);
    NSBitmapImageRep *bitmap=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:(NSInteger)size.width pixelsHigh:(NSInteger)size.height bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    NSGraphicsContext *context=[NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
    [NSGraphicsContext saveGraphicsState]; [NSGraphicsContext setCurrentContext:context];
    [[NSColor colorWithSRGBRed:0.11 green:0.15 blue:0.20 alpha:1] setFill]; NSRectFill(NSMakeRect(0,0,size.width,size.height));
    for(NSUInteger i=0;i<names.count;i++) {
        NSString *file=[directory stringByAppendingPathComponent:[names[i] stringByAppendingString:@".png"]];
        NSImage *image=[[NSImage alloc] initWithContentsOfFile:file];
        if(!image) { [NSGraphicsContext restoreGraphicsState]; return NO; }
        [image drawInRect:NSMakeRect(gap+(i%3)*(width+gap),gap+(1-i/3)*(height+gap),width,height) fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1];
    }
    [NSGraphicsContext restoreGraphicsState];
    return [[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:[directory stringByAppendingPathComponent:@"contact-sheet.png"] atomically:YES];
}
int main(int argc,const char *argv[]) {
    @autoreleasepool {
        if(argc!=2) { fprintf(stderr,"Usage: ReleaseScreenshots OUTPUT_DIRECTORY\n"); return 1; }
        [NSApplication sharedApplication];
        NSString *directory=[NSString stringWithUTF8String:argv[1]];
        [NSFileManager.defaultManager createDirectoryAtPath:directory withIntermediateDirectories:YES attributes:nil error:nil];
        PopoverController *controller=[PopoverController new];
        NSView *root=controller.view;
        root.appearance=[NSAppearance appearanceNamed:NSAppearanceNameAqua];
        NSWindow *host=[[NSWindow alloc] initWithContentRect:root.bounds styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
        host.appearance=root.appearance;
        host.contentView=root;
        [controller showTemperature:@65 state:@"Nominal" readings:@{@"Tp05":@64.3,@"Tp0D":@65,@"Tp0L":@63.7} sensorLabels:@[@"P-core group 1",@"P-core group 2",@"P-core group 3"] sampled:@"Example sample" communityMapped:YES];
        NSArray *names=@[@"nominal",@"fair",@"serious",@"critical"];
        for(NSInteger index=1;index<=4;index++) {
            [controller selectPreview:index];
            [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.6]];
            if(!Capture(controller,directory,names[index-1])) return 2;
        }
        [controller selectTab:ThermoTabSensors];
        if(!Capture(controller,directory,@"sensors")) return 2;
        [controller selectTab:ThermoTabActivity];
        [controller showCPU:@{@"processes":@[@{@"name":@"Video Editor",@"cpu_percent":@42.6},@{@"name":@"Web Browser",@"cpu_percent":@21.4},@{@"name":@"WindowServer",@"cpu_percent":@12.1}],@"matched":@350,@"visible":@420} sampled:@"Demo" sampling:NO];
        if(!Capture(controller,directory,@"activity") || !ContactSheet(directory)) return 2;
        return 0;
    }
}
