#include <IOKit/IOKitLib.h>
#include <stdio.h>
#include <stdint.h>
#include <string.h>
typedef struct { int8_t major,minor,build,reserved; uint16_t release; } SMCVersion;
typedef struct { uint16_t version,length; uint32_t cpuPLimit,gpuPLimit,memPLimit; } SMCPLimitData;
typedef struct { uint32_t dataSize,dataType; uint8_t dataAttributes; } SMCKeyInfoData;
typedef struct { uint32_t key; SMCVersion vers; SMCPLimitData pLimitData; SMCKeyInfoData keyInfo; uint8_t result,status,data8; uint32_t data32; uint8_t bytes[32]; } SMCParamStruct;
uint32_t key(const char *s){return ((uint32_t)(unsigned char)s[0]<<24)|((uint32_t)(unsigned char)s[1]<<16)|((uint32_t)(unsigned char)s[2]<<8)|(unsigned char)s[3];}
void keystr(uint32_t key,char *s){s[0]=key>>24;s[1]=key>>16;s[2]=key>>8;s[3]=key;s[4]=0;}
kern_return_t call(io_connect_t conn, SMCParamStruct *in, SMCParamStruct *out) {size_t sz=sizeof(*out); memset(out,0,sz); return IOConnectCallStructMethod(conn,2,in,sizeof(*in),out,&sz);}
int main(){
 io_service_t service=IOServiceGetMatchingService(kIOMainPortDefault,IOServiceMatching("AppleSMC"));
 if(!service){puts("Service unavailable");return 1;}
 io_connect_t conn=0; kern_return_t rc=IOServiceOpen(service,mach_task_self(),0,&conn); IOObjectRelease(service);
 printf("open rc=%d size=%zu\n",rc,sizeof(SMCParamStruct)); if(rc) return 1;
 const char *keys[]={"#KEY","Tp01","Tp05","Tp0D","Tp0H","Tp0L","Tp0P","Tg05","Tg0D","TC0P","TC0C","TG0P","TB0T","TaLP","TeLP","Tm0P","TCHP"};
 for(size_t i=0;i<sizeof(keys)/sizeof(keys[0]);i++) {
 SMCParamStruct in={0},out={0};in.key=key(keys[i]);in.data8=9;rc=call(conn,&in,&out);
 printf("%s info rc=%x result=%u size=%u type=%08x ",keys[i],rc,out.result,out.keyInfo.dataSize,out.keyInfo.dataType);
 if(rc||out.result||out.keyInfo.dataSize>32){puts("");continue;}
 uint32_t dtype=out.keyInfo.dataType;in.keyInfo.dataSize=out.keyInfo.dataSize;in.data8=5;rc=call(conn,&in,&out); printf("read rc=%x result=%u",rc,out.result);
 if(!rc&&!out.result){for(uint32_t a=0;a<in.keyInfo.dataSize;a++)printf(" %02x",out.bytes[a]); if(dtype==key("flt ")&&in.keyInfo.dataSize==4){float f;memcpy(&f,out.bytes,4);printf(" float=%f",f);}}
 puts("");
 }
 IOServiceClose(conn);
}
