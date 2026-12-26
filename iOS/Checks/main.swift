import Foundation
var cal = Calendar(identifier:.gregorian)
cal.timeZone = TimeZone(identifier:"America/New_York")!
for (month,day,hours) in [(3,8,23),(11,1,25)] {
    let start=cal.date(from:DateComponents(year:2026,month:month,day:day))!
    precondition(Timing.midnight(after:start,calendar:cal).timeIntervalSince(start)==Double(hours)*3600)
    precondition(Timing(weekdays:[1],from:0,to:0).slots(around:start,calendar:cal)[0].end.timeIntervalSince(start)==Double(hours)*3600)
}
let fri=Timing(weekdays:[6],from:1320,to:60)
let sat=Timing(weekdays:[7],from:60,to:80)
precondition(!fri.conflicts(sat))
precondition(fri.conflicts(Timing(weekdays:[7],from:30,to:80)))
precondition(Timing(weekdays:[7],from:1380,to:60).conflicts(Timing(weekdays:[1],from:0,to:30)))
let now=Date()
precondition(Timing(start:now,end:now.addingTimeInterval(900)).canMonitor)
precondition(!Timing(start:now,end:now.addingTimeInterval(899)).canMonitor)
print("Swift timing checks passed")
