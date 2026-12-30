package study.still.focus;
import java.time.*;
import java.util.*;
public final class StrictHours {
    public static void main(String[] args) {
        ZoneId zone=ZoneId.of("Asia/Karachi");
        Clockwork.Plan plan=new Clockwork.Plan();
        plan.strict=true;plan.from=480;plan.to=960;plan.days=31;
        LocalDate monday=LocalDate.of(2026,1,5);
        Set<String> apps=new HashSet<>(Arrays.asList("com.instagram.android","com.facebook.katana","com.whatsapp"));
        for(int d=0;d<7;d++){
            for(int minute:new int[]{479,480,600,959,960,961}){
                long now=monday.plusDays(d).atStartOfDay(zone).plusMinutes(minute).toInstant().toEpochMilli();
                boolean active=plan.windows(now,zone).stream().anyMatch(w->w.contains(now));
                boolean expected=d<5 && minute>=480 && minute<960;
                Clockwork.Window w=plan.on(monday.plusDays(d),zone);
                if(Clockwork.protects(w,now,null)!=expected || Clockwork.protects(w,now,plan.id)!=expected ||
                    Clockwork.protects(w,now,"another"))throw new AssertionError("Edit guard");
                plan.strict=false;
                if(Clockwork.protects(w,now,null))throw new AssertionError("Ordinary mode locked");
                plan.strict=true;
                if(expected!=active)throw new AssertionError("Boundary "+d+" "+minute);
                for(String pkg:apps)
                    if(PauseRules.applies(true,active,"study",apps,pkg,false,true,false)!=expected)
                        throw new AssertionError("Selection "+pkg);
                if(PauseRules.applies(true,active,"study",apps,"com.android.dialer",true,true,true))
                    throw new AssertionError("Dialer must remain available");
            }
        }
        System.out.println("Verified 42 boundary and weekday combinations.");
    }
}
