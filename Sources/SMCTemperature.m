#import "SMCTemperature.h"
#import <IOKit/IOKitLib.h>
#import <math.h>
#import <string.h>

typedef struct { int8_t major, minor, build, reserved; uint16_t release; } SMCVersion;
typedef struct { uint16_t version, length; uint32_t cpuPLimit, gpuPLimit, memPLimit; } SMCPLimit;
typedef struct { uint32_t dataSize, dataType; uint8_t dataAttributes; } SMCKeyInfo;
typedef struct {
    uint32_t key; SMCVersion vers; SMCPLimit limits; SMCKeyInfo keyInfo;
    uint8_t result, status, data8; uint32_t data32; uint8_t bytes[32];
} SMCParameter;
_Static_assert(sizeof(SMCParameter) == 80, "Unexpected SMC wire layout");
// Read-only commands: GetKeyInfo=9, ReadKey=5. No write command exists in this app.
enum { GetKeyInfo = 9, ReadKey = 5, SMCHandleUserClient = 2 };
uint32_t SMCKey(const char *s) {
    return ((uint32_t)(uint8_t)s[0]<<24)|((uint32_t)(uint8_t)s[1]<<16)|((uint32_t)(uint8_t)s[2]<<8)|(uint8_t)s[3];
}
static BOOL plausible(double v) { return isfinite(v) && v > 0 && v <= 125; }
NSNumber *DecodeTemperature(uint32_t type, const uint8_t *bytes, uint32_t size) {
    double result;
    if (!bytes) return nil;
    if (type==SMCKey("flt ") && size==4) {
        float f; memcpy(&f,bytes,4); result=f; // observed native-endian float on this Apple Silicon Mac
    } else if (type==SMCKey("sp78") && size==2) {
        int16_t raw=(int16_t)(((uint16_t)bytes[0]<<8)|bytes[1]); result=raw/256.0;
    } else return nil;
    return plausible(result) ? @(result) : nil;
}
static BOOL smcCall(io_connect_t conn, SMCParameter *in, SMCParameter *out) {
    size_t size=sizeof(*out); memset(out,0,size);
    kern_return_t rc=IOConnectCallStructMethod(conn,SMCHandleUserClient,in,sizeof(*in),out,&size);
    return rc==KERN_SUCCESS && size==sizeof(*out) && out->result==0;
}
static NSNumber *readKey(io_connect_t conn,const char *key) {
    SMCParameter in={0},out={0}; in.key=SMCKey(key); in.data8=GetKeyInfo;
    if (!smcCall(conn,&in,&out)) return nil;
    uint32_t len=out.keyInfo.dataSize, type=out.keyInfo.dataType;
    if (!len || len>sizeof(out.bytes)) return nil;
    in.keyInfo.dataSize=len; in.data8=ReadKey;
    if (!smcCall(conn,&in,&out)) return nil;
    return DecodeTemperature(type,out.bytes,len);
}
// Main-thread-only callers. Reuse one read-only connection to avoid opening a user client each poll.
static io_connect_t cachedConnection=0;
void CloseTemperatureSensors(void) {
    if (cachedConnection) IOServiceClose(cachedConnection);
    cachedConnection=0;
}
static BOOL openConnection(void) {
    if (cachedConnection) return YES;
    io_service_t service=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("AppleSMC"));
    if (!service) return NO;
    io_connect_t conn=0; kern_return_t rc=IOServiceOpen(service,mach_task_self(),0,&conn);
    IOObjectRelease(service);
    if (rc!=KERN_SUCCESS) return NO;
    cachedConnection=conn; return YES;
}
NSDictionary<NSString *,NSNumber *> *ReadTemperatureSensors(void) {
    NSMutableDictionary *result=[NSMutableDictionary dictionaryWithCapacity:3];
    if (!openConnection()) return result;
    // Verified keys on the target M3 Max; exact Apple sensor locations are undocumented.
    const char *keys[]={"Tp05","Tp0D","Tp0L"};
    for (NSUInteger i=0;i<sizeof(keys)/sizeof(keys[0]);i++) {
        NSNumber *n=readKey(cachedConnection,keys[i]);
        if (n) result[[NSString stringWithUTF8String:keys[i]]]=n;
    }
    // Recover on the next refresh if the cached connection becomes invalid.
    if (!result.count) CloseTemperatureSensors();
    return [result copy];
}
NSNumber *HighestTemperature(NSDictionary<NSString *,NSNumber *> *sample) {
    NSNumber *max=nil;
    for (NSNumber *n in sample.allValues) {
        if ([n isKindOfClass:NSNumber.class] && plausible(n.doubleValue) &&
            (!max || n.doubleValue > max.doubleValue)) max=n;
    }
    return max;
}
