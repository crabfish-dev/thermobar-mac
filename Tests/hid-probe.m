#import <Foundation/Foundation.h>
#import <dlfcn.h>
typedef CFTypeRef (*Create)(CFAllocatorRef);
typedef void (*Matching)(CFTypeRef, CFDictionaryRef);
typedef CFArrayRef (*Services)(CFTypeRef);
typedef CFTypeRef (*Property)(CFTypeRef, CFStringRef);
typedef CFTypeRef (*Event)(CFTypeRef, int64_t, int32_t, int64_t);
typedef double (*FloatValue)(CFTypeRef, int32_t);
int main(void) {
  @autoreleasepool {
    void *h=dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_LAZY|RTLD_LOCAL);
    Create create=dlsym(h,"IOHIDEventSystemClientCreateSimpleClient"); Matching match=dlsym(h,"IOHIDEventSystemClientSetMatching"); Services services=dlsym(h,"IOHIDEventSystemClientCopyServices"); Property prop=dlsym(h,"IOHIDServiceClientCopyProperty"); Event event=dlsym(h,"IOHIDServiceClientCopyEvent"); FloatValue value=dlsym(h,"IOHIDEventGetFloatValue");
    if(!create||!match||!services||!prop||!event||!value){puts("Missing symbols");return 1;}
    CFTypeRef client=create(kCFAllocatorDefault); if(!client){puts("No client");return 2;}
    NSDictionary *m=@{@"PrimaryUsagePage":@0xff00,@"PrimaryUsage":@5}; match(client,(__bridge CFDictionaryRef)m);
    CFArrayRef array=services(client); if(!array){puts("No services"); CFRelease(client); return 3;}
    for(id s in (__bridge NSArray*)array){CFTypeRef service=(__bridge CFTypeRef)s; CFTypeRef raw=prop(service,CFSTR("Product")); if(!raw)continue; NSString *name=CFBridgingRelease(raw); CFTypeRef ev=event(service,15,0,0); if(ev){double temp=value(ev,15<<16); printf("%s: %.3f\n",name.UTF8String,temp);CFRelease(ev);}else printf("%s: no event\n",name.UTF8String);}
    CFRelease(array);CFRelease(client);
  }
}
