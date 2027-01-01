#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
/// A read-only sample of the explicitly supported sensors. Missing or invalid values are omitted.
NSDictionary<NSString *, NSNumber *> *ReadTemperatureSensors(void);
/// Close the cached read-only connection (main-thread callers only).
void CloseTemperatureSensors(void);
/// Highest plausible Celsius reading in a sample. Nil if no usable reading.
NSNumber * _Nullable HighestTemperature(NSDictionary<NSString *, NSNumber *> *sample);
/// Decode a supported SMC temperature type, validating payload length and physical range.
NSNumber * _Nullable DecodeTemperature(uint32_t type, const uint8_t * _Nullable bytes, uint32_t size);
uint32_t SMCKey(const char *s);
NS_ASSUME_NONNULL_END
