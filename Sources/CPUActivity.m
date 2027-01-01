#import "CPUActivity.h"
#import <libproc.h>
#import <sys/resource.h>
#import <math.h>
#import <mach/mach_time.h>
#import <unistd.h>

NSNumber *CPUPercent(uint64_t beforeStart, uint64_t afterStart, uint64_t beforeCPU, uint64_t afterCPU, NSTimeInterval elapsed) {
    if (beforeStart!=afterStart || afterCPU<beforeCPU || !(elapsed>0) || !isfinite(elapsed)) return nil;
    return @((double)(afterCPU-beforeCPU)/1e9/elapsed*100.0);
}
@interface CPUCounter : NSObject
@property(nonatomic) uint64_t start;
@property(nonatomic) uint64_t cpu;
@end
@implementation CPUCounter
@end
static NSDictionary<NSNumber *, CPUCounter *> *counters(NSUInteger *total) {
    int capacity=proc_listallpids(NULL,0)+128;
    if (capacity<128 || capacity>1000000) { *total=0; return @{}; }
    NSMutableData *data=[NSMutableData dataWithLength:(NSUInteger)capacity*sizeof(pid_t)];
    pid_t *pids=data.mutableBytes;
    int count=proc_listallpids(pids,(int)data.length);
    if (count<0) { *total=0; return @{}; }
    count=MIN(count,capacity); *total=(NSUInteger)count;
    NSMutableDictionary *out=[NSMutableDictionary dictionaryWithCapacity:(NSUInteger)count];
    for (int i=0;i<count;i++) {
        if (pids[i]<=0 || pids[i]==getpid()) continue;
        struct rusage_info_v2 r={0};
        if (proc_pid_rusage(pids[i],RUSAGE_INFO_V2,(rusage_info_t*)&r)!=0) continue;
        CPUCounter *c=[CPUCounter new]; c.start=r.ri_proc_start_abstime; c.cpu=r.ri_user_time+r.ri_system_time;
        // Darwin process counters are Mach absolute units on this Apple Silicon machine.
        static mach_timebase_info_data_t scale; static dispatch_once_t once;
        dispatch_once(&once, ^{ mach_timebase_info(&scale); });
        if (!scale.denom) continue;
        c.cpu=(uint64_t)((long double)c.cpu*scale.numer/scale.denom);
        out[@(pids[i])]=c;
    }
    return out;
}
NSDictionary<NSString *,id> *SampleCPUActivity(NSTimeInterval seconds) {
    seconds=MAX(0.1,MIN(seconds,5));
    NSUInteger firstTotal=0,secondTotal=0;
    NSTimeInterval start=NSProcessInfo.processInfo.systemUptime;
    NSDictionary *before=counters(&firstTotal);
    [NSThread sleepForTimeInterval:seconds];
    NSTimeInterval end=NSProcessInfo.processInfo.systemUptime;
    NSDictionary *after=counters(&secondTotal);
    NSMutableArray *rows=[NSMutableArray array]; NSUInteger matched=0;
    for (NSNumber *pid in after) {
        CPUCounter *a=after[pid], *b=before[pid]; if (!b) continue;
        NSNumber *usage=CPUPercent(b.start,a.start,b.cpu,a.cpu,end-start);
        if (!usage) continue;
        matched++;
        if (usage.doubleValue<0.5) continue;
        [rows addObject:@{@"pid":pid,@"cpu_percent":usage}];
    }
    [rows sortUsingComparator:^NSComparisonResult(NSDictionary *a,NSDictionary *b){return [b[@"cpu_percent"] compare:a[@"cpu_percent"]];}];
    NSMutableArray *leaders=[NSMutableArray arrayWithCapacity:3];
    for (NSDictionary *row in rows) {
        // Recheck identity before looking up names; a process may have exited after sampling.
        pid_t pid=[row[@"pid"] intValue]; struct rusage_info_v2 r={0};
        CPUCounter *identity=after[row[@"pid"]];
        if (proc_pid_rusage(pid,RUSAGE_INFO_V2,(rusage_info_t*)&r)!=0 || r.ri_proc_start_abstime!=identity.start) continue;
        char name[PROC_PIDPATHINFO_MAXSIZE]={0};
        if (proc_name(pid,name,sizeof(name))<=0) continue;
        NSString *label=[NSString stringWithUTF8String:name]; if(!label) continue;
        [leaders addObject:@{@"name":label,@"pid":@(pid),@"cpu_percent":row[@"cpu_percent"]}]; if(leaders.count==3) break;
    }
    return @{@"processes":leaders,@"matched":@(matched),@"visible":@(secondTotal),@"elapsed_seconds":@(end-start)};
}
