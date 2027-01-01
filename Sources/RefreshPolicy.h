#import <Foundation/Foundation.h>
// Deliberately coalesce background wakeups; rapid reads are only useful while inspecting or during elevated thermal pressure.
static inline NSTimeInterval RefreshInterval(NSProcessInfoThermalState state, BOOL menuOpen) {
    if (menuOpen) return 5;
    switch (state) {
        case NSProcessInfoThermalStateNominal: return 30;
        case NSProcessInfoThermalStateFair: return 10;
        case NSProcessInfoThermalStateSerious:
        case NSProcessInfoThermalStateCritical: return 5;
        default: return 10;
    }
}
