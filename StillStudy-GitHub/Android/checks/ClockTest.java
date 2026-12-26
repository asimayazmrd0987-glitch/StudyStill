package study.still.focus;
import java.time.*;
import static study.still.focus.Clockwork.*;
public class ClockTest {
    static long instant(String t){return Instant.parse(t).toEpochMilli();}
    static void require(boolean v){if(!v)throw new AssertionError();}
    public static void main(String[] args) {
        ZoneId z=ZoneId.of("UTC");
        Plan fri=new Plan();fri.days=16;fri.from=1320;fri.to=60;
        Plan sat=new Plan();sat.days=32;sat.from=30;sat.to=90;
        require(conflict(fri,sat,z));
        sat.from=60;require(!conflict(fri,sat,z));
        long n=instant("2026-04-04T00:30:00Z");
        Window w=fri.windows(n,z).get(0);
        require(w.contains(n)&&!w.contains(w.end)&&w.contains(w.start));
        Plan fixed=new Plan();fixed.start=n;fixed.end=n+900000;
        require(conflict(fixed,fri,z));fri.skipped=w.start;
        require(!conflict(fixed,fri,z));
        require(fri.windows(n,z).get(0).start-w.start==7*86400000L);
        Plan sun=new Plan();sun.days=64;sun.from=1410;sun.to=30;
        Plan mon=new Plan();mon.days=1;mon.from=0;mon.to=20;
        require(conflict(mon,sun,z));mon.enabled=false;require(!conflict(mon,sun,z));
        sun.from=0;sun.to=0;
        z=ZoneId.of("America/New_York");
        w=sun.on(LocalDate.parse("2026-03-08"),z);
        require(w.end-w.start==23*3600000L);
        w=sun.on(LocalDate.parse("2026-11-01"),z);
        require(w.end-w.start==25*3600000L);
        System.out.println("Android scheduling checks passed");
    }
}
