package study.still.focus;
import java.util.*;
public final class PauseRulesTest {
    static final Set<String> chosen=new HashSet<>(Arrays.asList("com.instagram.android","com.whatsapp"));
    static void expect(boolean answer, boolean consent, boolean running, String profile, String app,
            boolean safe, boolean launcher, boolean system){
        if(PauseRules.applies(consent,running,profile,chosen,app,safe,launcher,system)!=answer)
            throw new AssertionError(app+" / "+profile);
    }
    public static void main(String[] args){
        for(String app:chosen){
            expect(true,true,true,"study",app,false,true,false);
            expect(false,false,true,"study",app,false,true,false);
            expect(false,true,false,"study",app,false,true,false);
            expect(false,true,true,"timer",app,false,true,false);
            expect(false,true,true,"study",app,true,true,false);
            expect(false,true,true,"study",app,false,false,false);
            expect(false,true,true,"essential",app,false,true,false);
        }
        expect(false,true,true,"study","books",false,true,false);
        expect(false,true,true,"essential","phone",true,true,true);
        expect(true,true,true,"essential","game",false,true,false);
        expect(false,true,true,"essential","settings",false,true,true);
        expect(false,true,true,"unknown","game",false,true,false);
        System.out.println("19 auto-pause decisions passed");
    }
}
