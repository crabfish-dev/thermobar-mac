#import <Foundation/Foundation.h>
#import "../Sources/SMCTemperature.h"
#import <math.h>
#import "../Sources/RefreshPolicy.h"
#import "../Sources/CPUActivity.h"
#import "../Sources/ThermometerView.h"
#import "../Sources/PopoverController.h"
#define CHECK(c) do { if (!(c)) { fprintf(stderr,"Failed: %s at %d\n",#c,__LINE__); return 1; } count++; } while(0)
int main(void) {
 @autoreleasepool {
  int count=0;
  float f=64.75; uint8_t bytes[4]; memcpy(bytes,&f,4);
  CHECK([DecodeTemperature(SMCKey("flt "),bytes,4) doubleValue]==64.75);
  CHECK(DecodeTemperature(SMCKey("flt "),bytes,2)==nil);
  CHECK(DecodeTemperature(SMCKey("junk"),bytes,4)==nil);
  CHECK(DecodeTemperature(SMCKey("flt "),NULL,4)==nil);
  f=NAN; memcpy(bytes,&f,4); CHECK(DecodeTemperature(SMCKey("flt "),bytes,4)==nil);
  f=126.0; memcpy(bytes,&f,4); CHECK(DecodeTemperature(SMCKey("flt "),bytes,4)==nil);
  f=0.0; memcpy(bytes,&f,4); CHECK(DecodeTemperature(SMCKey("flt "),bytes,4)==nil);
  uint8_t fixed[2]={0x31,0x80}; CHECK([DecodeTemperature(SMCKey("sp78"),fixed,2) doubleValue]==49.5);
  uint8_t negative[2]={0xff,0x00}; CHECK(DecodeTemperature(SMCKey("sp78"),negative,2)==nil);
  CHECK(HighestTemperature(@{})==nil);
  CHECK([HighestTemperature(@{@"Tp05":@64.7,@"Tp0D":@65.2,@"Tp0L":@64.1}) doubleValue]==65.2);
  CHECK([HighestTemperature(@{@"Tp05":@0,@"Tp0D":@61,@"Tp0L":@200}) doubleValue]==61);
  CHECK(HighestTemperature(@{@"Tp05":@200,@"Tp0D":@0})==nil);
  CHECK(RefreshInterval(NSProcessInfoThermalStateNominal,NO)==30);
  CHECK(RefreshInterval(NSProcessInfoThermalStateFair,NO)==10);
  CHECK(RefreshInterval(NSProcessInfoThermalStateSerious,NO)==5);
  CHECK(RefreshInterval(NSProcessInfoThermalStateCritical,NO)==5);
  CHECK(RefreshInterval(NSProcessInfoThermalStateNominal,YES)==5);
  CHECK(RefreshInterval((NSProcessInfoThermalState)99,NO)==10);
  CHECK(fabs(CPUPercent(1,1,10,1000000010,2).doubleValue-50.0)<0.001);
  CHECK(CPUPercent(1,2,10,100,2)==nil);
  CHECK(CPUPercent(1,1,100,90,2)==nil);
  CHECK(CPUPercent(1,1,1,2,0)==nil);
  CHECK(CPUPercent(1,1,1,2000000001,1).doubleValue==200.0);
  CHECK(ThermometerLevel(nil)==0);
  CHECK(ThermometerLevel(@0)==0);
  CHECK(fabs(ThermometerLevel(@65)-0.65)<0.001);
  CHECK(ThermometerLevel(@125)==1);
  CHECK(!ShouldSampleCPU(NO,ThermoTabActivity));
  CHECK(!ShouldSampleCPU(YES,ThermoTabOverview));
  CHECK(!ShouldSampleCPU(YES,ThermoTabSensors));
  CHECK(ShouldSampleCPU(YES,ThermoTabActivity));
  printf("%d checks passed\n",count);
 }
}
