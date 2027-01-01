#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
/// A two-snapshot, read-only process CPU activity estimate. Call off the main thread.
NSDictionary<NSString *,id> *SampleCPUActivity(NSTimeInterval seconds);
/// Estimate CPU % of one core from nanosecond counters. A PID reuse or invalid delta is omitted.
NSNumber * _Nullable CPUPercent(uint64_t beforeStart, uint64_t afterStart, uint64_t beforeCPU, uint64_t afterCPU, NSTimeInterval elapsed);
NS_ASSUME_NONNULL_END
