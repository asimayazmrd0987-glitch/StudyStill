package study.still.focus;

import java.time.*;
import java.util.*;

final class Clockwork {
    // Times for a repeating plan are wall minutes. Bits zero through six mean Monday through Sunday.
    static class Plan {
        String id = UUID.randomUUID().toString();
        long start, end, skipped = -1;
        int days, from, to;
        boolean enabled = true, strict;
        int duration() { int n=(to-from+1440)%1440;return n==0?1440:n; }
        Window on(LocalDate day, ZoneId zone) {
            if ((days & (1 << (day.getDayOfWeek().getValue()-1)))==0) return null;
            LocalDateTime a=day.atStartOfDay().plusMinutes(from);
            LocalDateTime b=a.plusMinutes(duration());
            long begin=a.atZone(zone).toInstant().toEpochMilli();
            long finish=b.atZone(zone).toInstant().toEpochMilli();
            return finish>begin?new Window(this,begin,finish):null;
        }
        List<Window> windows(long now, ZoneId zone) {
            List<Window> out=new ArrayList<>();
            if(!enabled)return out;
            if(days==0){if(end>now && start!=skipped)out.add(new Window(this,start,end));return out;}
            LocalDate d=Instant.ofEpochMilli(now).atZone(zone).toLocalDate();
            for(int i=-1;i<=8;i++){
                Window w=on(d.plusDays(i),zone);
                if(w!=null && w.end>now && w.start!=skipped)out.add(w);
            }
            return out;
        }
    }
    static class Window {
        final Plan plan; final long start,end;
        Window(Plan p,long a,long b){plan=p;start=a;end=b;}
        String key(){return plan.id+"@"+start;}
        boolean contains(long n){return start<=n && n<end;}
        boolean overlaps(Window b){return start<b.end && b.start<end;}
    }
    static boolean locked(Window active,long now){
        return active!=null && active.contains(now) && active.plan.strict;
    }
    static boolean protects(Window active,long now,String id){
        return locked(active,now) && (id==null || active.plan.id.equals(id));
    }
    static boolean conflict(Plan a,Plan b,ZoneId zone){
        if(!a.enabled||!b.enabled)return false;
        if(a.days!=0 && b.days!=0){
            for(int i=0;i<7;i++)if((a.days&(1<<i))!=0)
                for(int j=-7;j<14;j++)if((b.days&(1<<((j+7)%7)))!=0){
                    int x=i*1440+a.from,y=j*1440+b.from;
                    if(x<y+b.duration() && y<x+a.duration())return true;
                }
            return false;
        }
        if(a.days!=0)return conflict(b,a,zone);
        Window fixed=new Window(a,a.start,a.end);
        if(b.days==0)return fixed.overlaps(new Window(b,b.start,b.end));
        for(Window w:b.windows(a.start,zone))if(fixed.overlaps(w))return true;
        return false;
    }
}
