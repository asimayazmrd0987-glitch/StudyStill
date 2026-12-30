package study.still.focus;

import android.app.*;
import android.content.*;
import android.content.pm.*;
import android.provider.Settings;
import android.telecom.TelecomManager;


import java.time.*;
import java.util.*;
import org.json.*;
import static study.still.focus.Clockwork.*;

final class Store {
    static final class Entry extends Plan {
        String title,mode;
        final Set<String> apps=new HashSet<>();
        Entry(JSONObject o)throws JSONException{
            id=o.optString("id",id);title=o.optString("title","Study");mode=o.getString("mode");
            strict=o.optBoolean("strict",false)&&mode.equals("study");
            enabled=o.optBoolean("enabled",true);days=o.optInt("days");
            start=o.optLong("start");end=o.optLong("end");skipped=o.optLong("skipped",-1);
            from=o.optInt("from");to=o.optInt("to");
            JSONArray arr=o.getJSONArray("apps");
            for(int i=0;i<arr.length();i++)apps.add(arr.getString(i));
        }
        JSONObject json()throws JSONException{
            return new JSONObject().put("id",id).put("strict",strict).put("title",title).put("mode",mode).put("enabled",enabled)
                .put("days",days).put("start",start).put("end",end).put("skipped",skipped)
                .put("from",from).put("to",to).put("apps",new JSONArray(apps));
        }
    }
    final Context ctx;
    final SharedPreferences prefs;
    final ArrayList<Entry> plans=new ArrayList<>();
    JSONArray log;
    final long now=System.currentTimeMillis();
    final ZoneId zone=ZoneId.systemDefault();
    Window active;
    long next=Long.MAX_VALUE;
    boolean ready;
    Store(Context c)throws JSONException{
        ctx=c.getApplicationContext();prefs=ctx.getSharedPreferences("still",0);
        JSONArray arr=new JSONArray(prefs.getString("plans","[]"));
        for(int i=0;i<arr.length();i++)plans.add(new Entry(arr.getJSONObject(i)));
        log=new JSONArray(prefs.getString("log","[]"));
        ready=prefs.getBoolean("consent",false)&&FocusService.connected();
        scan();
    }
    void scan(){
        active=null;next=Long.MAX_VALUE;
        for(Entry p:plans)for(Window w:p.windows(now,zone)){
            if(w.contains(now)){if(active==null)active=w;next=Math.min(next,w.end);}
            else next=Math.min(next,w.start);
        }
    }
    static Intent launcher(String category){return new Intent(Intent.ACTION_MAIN).addCategory(category);}
    static boolean safe(Context ctx,String pkg){
        if(pkg==null||pkg.equals(ctx.getPackageName())||pkg.equals("android")||pkg.startsWith("com.android.systemui")||
            pkg.equals("com.android.settings")||pkg.contains("permissioncontroller")||pkg.contains("incallui")||
            pkg.contains("emergency")||pkg.contains("dialer")||pkg.contains(".telecom")||pkg.contains("packageinstaller"))return true;
        TelecomManager tel=ctx.getSystemService(TelecomManager.class);
        if(tel!=null&&pkg.equals(tel.getDefaultDialerPackage()))return true;
        PackageManager pm=ctx.getPackageManager();
        for(Intent in:new Intent[]{launcher(Intent.CATEGORY_HOME),new Intent(Intent.ACTION_DIAL),new Intent(Settings.ACTION_SETTINGS)}){
            for(ResolveInfo r:pm.queryIntentActivities(in,0))if(pkg.equals(r.activityInfo.packageName))return true;
        }
        String keyboard=Settings.Secure.getString(ctx.getContentResolver(),Settings.Secure.DEFAULT_INPUT_METHOD);
        return keyboard!=null&&keyboard.startsWith(pkg+"/");
    }
    boolean blocks(String name){
        if(!ready||active==null)return false;
        Entry e=(Entry)active.plan;
        if(e.mode.equals("timer"))return false;
        try{
            PackageManager pm=ctx.getPackageManager();
            if(safe(ctx,name)||pm.getLaunchIntentForPackage(name)==null)return false;
            boolean system=(pm.getApplicationInfo(name,0).flags&ApplicationInfo.FLAG_SYSTEM)!=0;
            return PauseRules.applies(ready,active.contains(now),e.mode,e.apps,name,false,true,system);
        }catch(Exception ignored){return false;}
    }
    boolean locked(){
        return Clockwork.locked(active,now);
    }
    void requireEditable(String id){
        if(Clockwork.protects(active,now,id))
            throw new IllegalArgumentException("Strict session in progress. Wait until the scheduled end.");
    }
    void add(Entry e) {
        requireEditable(e.id);
        if(e.title.length()>80||!Arrays.asList("study","essential","timer").contains(e.mode))throw new IllegalArgumentException("Review your profile.");
        if(e.mode.equals("study")&&e.apps.isEmpty())throw new IllegalArgumentException("Choose an app to pause first.");
        if(!e.mode.equals("timer")&&!ready&&e.enabled)throw new IllegalArgumentException("Enable app pause first or use Timer only.");
        if(e.days<0||e.days>127||e.from<0||e.from>=1440||e.to<0||e.to>=1440||
            (e.days==0&&(e.start>=e.end||e.end<=now||e.end-e.start>26*3600000L)))throw new IllegalArgumentException("Review the start and end times.");
        for(Entry p:plans)if(!p.id.equals(e.id)&&conflict(e,p,zone))throw new IllegalArgumentException("Overlaps another session. Choose a different time.");
        plans.removeIf(p->p.id.equals(e.id));plans.add(e);scan();
    }
    void end(){
        requireEditable(null);
        if(active!=null){if(active.plan.days==0)plans.remove(active.plan);else active.plan.skipped=active.start;}
        scan();
    }
    void stopAll(){requireEditable(null);for(Entry e:plans)e.enabled=false;plans.removeIf(p->p.days==0);scan();}
    JSONObject window(Window w)throws JSONException{
        if(w==null)return null;
        return ((Entry)w.plan).json().put("actualStart",w.start).put("actualEnd",w.end).put("key",w.key());
    }
    void persist()throws JSONException{
        JSONObject old=new JSONObject(prefs.getString("active","{}"));
        String key=active==null?"":active.key();
        long finish=old.optLong("actualEnd");
        boolean track=prefs.getBoolean("history",true);
        if(!old.optString("key").equals(key)&&finish>0){
            if(track){
                JSONArray fresh=new JSONArray();
                fresh.put(new JSONObject().put("title",old.optString("title")).put("end",Math.min(finish,now))
                    .put("minutes",Math.max(0,(Math.min(finish,now)-old.optLong("actualStart"))/60000))
                    .put("result",finish<=now?"Finished":"Ended early"));
                for(int i=0;i<Math.min(49,log.length());i++)fresh.put(log.get(i));log=fresh;
            }
            if(finish<=now&&now-finish<1800000)Boundary.notifyEnd(ctx);
        }
        plans.removeIf(p->p.days==0&&p.end<=now);
        JSONArray array=new JSONArray();for(Entry e:plans)array.put(e.json());
        if(!prefs.edit().putString("plans",array.toString()).putString("log",log.toString())
            .putString("active",active==null?"{}":window(active).toString()).commit())throw new IllegalStateException("Could not save. Check device storage.");
        Boundary.arm(ctx,next);
    }
    JSONObject info()throws JSONException{
        JSONArray array=new JSONArray();
        for(Entry e:plans){
            List<Window> list=e.windows(now,zone);
            array.put(e.json().put("next",list.isEmpty()?0:list.get(0).start));
        }
        return new JSONObject().put("plans",array).put("log",log).put("active",window(active)).put("ready",ready)
            .put("consent",prefs.getBoolean("consent",false)).put("settings",new JSONObject(prefs.getString("settings","{}")))
            .put("history",prefs.getBoolean("history",true)).put("alerts",prefs.getBoolean("alerts",false))
            .put("notifyAllowed",ctx.getSystemService(NotificationManager.class).areNotificationsEnabled());
    }
}
