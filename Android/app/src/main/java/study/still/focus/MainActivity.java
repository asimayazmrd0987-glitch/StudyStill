package study.still.focus;
import android.app.*;
import android.content.*;
import android.content.pm.*;
import android.os.*;
import android.provider.Settings;
import android.widget.*;
import android.view.*;
import android.webkit.*;
import java.io.*;
import java.util.*;
import org.json.*;

public final class MainActivity extends Activity {
    private WebView web;
    private boolean loaded, simple;
    private final Handler ui = new Handler(Looper.getMainLooper());
    private final Runnable timeout = () -> { if(!loaded) fallbackView("Startup timeout"); };
    private LinearLayout column;
    private TextView line(String label,int size){
        TextView text=new TextView(this);
        text.setText(label);text.setTextSize(size);text.setTextColor(0xff173e32);
        text.setPadding(8,18,8,18);column.addView(text);return text;
    }
    private void button(String label,Runnable fn){
        Button b=new Button(this);b.setText(label);b.setAllCaps(false);
        b.setOnClickListener(v->fn.run());column.addView(b);
    }
    private void selectApps(){
        try{
            JSONArray apps=new JSONObject(new Bridge().call("apps","{}")).getJSONArray("apps");
            String[] names=new String[apps.length()];boolean[] checks=new boolean[apps.length()];
            Set<String> saved=getSharedPreferences("still",0).getStringSet("quickApps",Collections.emptySet());
            for(int i=0;i<names.length;i++){
                names[i]=apps.getJSONObject(i).getString("name");
                checks[i]=saved.contains(apps.getJSONObject(i).getString("id"));
            }
            new AlertDialog.Builder(this).setTitle("Apps to pause").setMultiChoiceItems(names,checks,(d,i,on)->checks[i]=on)
                .setPositiveButton("Save",(d,w)->{
                    Set<String> chosen=new HashSet<>();
                    for(int i=0;i<checks.length;i++)if(checks[i])chosen.add(apps.optJSONObject(i).optString("id"));
                    getSharedPreferences("still",0).edit().putStringSet("quickApps",chosen).apply();
                    fallbackView("Quick mode");
                }).setNegativeButton("Cancel",null).show();
        }catch(Exception ex){line("Could not read app list.",15);}
    }
    private void quick(boolean timer,int minutes){
        try{
            long t=System.currentTimeMillis();
            JSONObject x=new JSONObject().put("mode",timer?"timer":"study").put("title","Focus")
                .put("start",t).put("end",t+minutes*60000L)
                .put("apps",new JSONArray(getSharedPreferences("still",0).getStringSet("quickApps",Collections.emptySet())));
            JSONObject reply=new JSONObject(new Bridge().call("save",x.toString()));
            if(reply.has("error"))Toast.makeText(this,reply.optString("error"),Toast.LENGTH_LONG).show();
            fallbackView("Quick mode");
        }catch(Exception ex){line("Could not start the timer.",15);}
    }
    private String cause;
    private void fallbackView(String message){
        if(isFinishing()||isDestroyed())return;
        if(!simple)cause=message;
        simple=true;ui.removeCallbacksAndMessages(null);
        WebView old=web;web=null;
        ScrollView sc=new ScrollView(this);sc.setBackgroundColor(0xfff8f7ef);
        column=new LinearLayout(this);column.setOrientation(LinearLayout.VERTICAL);
        int pad=(int)(24*getResources().getDisplayMetrics().density);
        column.setPadding(pad,pad*3,pad,pad*3);sc.addView(column);setContentView(sc);
        if(old!=null)try{old.destroy();}catch(RuntimeException ignored){}
        line("Still Study",32).setTypeface(android.graphics.Typeface.SERIF);
        line("Quick mode • "+cause,15);
        boolean locked=false;
        try{
            JSONObject state=new JSONObject(new Bridge().call("state","{}"));
            JSONObject active=state.optJSONObject("active");
            if(state.has("error"))line("Storage unavailable. Check available space and restart.",16);
            else if(active!=null){
                long end=active.getLong("actualEnd");
                line("Ends at "+android.text.format.DateFormat.getTimeFormat(this).format(new Date(end)),25);
                line(active.optString("mode").equals("timer")?"Timer only":state.optBoolean("ready")?"App pause enabled":"App pause unavailable",16);
                locked=active.optBoolean("strict");
                if(locked)line("Strict session. Unlocks automatically at the end time.",16);
                else button("End session",()->{new Bridge().call("end","{}");fallbackView(cause);});
                ui.postDelayed(()->fallbackView(cause),Math.max(300,end-System.currentTimeMillis()+100));
            } else {
                EditText length=new EditText(this);length.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                length.setText("25");length.setHint("Minutes");length.setContentDescription("Minutes");line("Duration in minutes",16);column.addView(length);
                button("Start timer only",()->startQuick(length,true));
                int n=getSharedPreferences("still",0).getStringSet("quickApps",Collections.emptySet()).size();
                button("Choose apps to pause ("+n+")",this::selectApps);
                if(!state.optBoolean("ready"))button("Enable app pause",this::consent);
                else button("Start with app pause",()->startQuick(length,false));
            }
        }catch(Exception ex){line("Unable to read session status.",15);}
        if(!locked)button("Stop all restrictions",()->{new Bridge().call("stop","{}");fallbackView(cause);});
        line("Update Android System WebView and Chrome in Google Play, then retry the full screen.",15);
        button("Retry full screen",this::recreate);
    }
    private void startQuick(EditText box,boolean timer){
        try{int n=Integer.parseInt(box.getText().toString());if(n>0&&n<=1440){quick(timer,n);return;}}catch(NumberFormatException ignored){}
        box.setError("Enter 1 to 1,440 minutes");
    }

    @Override protected void onCreate(Bundle saved){
        super.onCreate(saved);
        if(Build.VERSION.SDK_INT>=33)getOnBackInvokedDispatcher().registerOnBackInvokedCallback(0,this::back);
        try{loadScreen();}catch(RuntimeException|LinkageError ex){fallbackView(ex.getClass().getSimpleName());}
    }
    private void loadScreen(){
        ui.postDelayed(timeout,9000);
        FrameLayout frame=new FrameLayout(this);frame.setBackgroundColor(0xff143f37);
        web=new WebView(this);frame.addView(web);
        if(Build.VERSION.SDK_INT>=30){
            getWindow().setDecorFitsSystemWindows(false);
            frame.setOnApplyWindowInsetsListener((v,i)->{
                android.graphics.Insets p=i.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.ime()|WindowInsets.Type.displayCutout());
                v.setPadding(p.left,p.top,p.right,p.bottom);return WindowInsets.CONSUMED;
            });
        }
        setContentView(frame);
        WebSettings settings=web.getSettings();settings.setAllowFileAccess(false);settings.setAllowContentAccess(false);
        settings.setBlockNetworkLoads(true);settings.setJavaScriptEnabled(true);
        web.setWebChromeClient(new WebChromeClient());
        web.setWebViewClient(new WebViewClient(){
            @Override public boolean onRenderProcessGone(WebView view,RenderProcessGoneDetail detail){
                fallbackView("Display service stopped");return true;
            }
            @Override public boolean shouldOverrideUrlLoading(WebView v,WebResourceRequest req){return true;}
        });
        web.addJavascriptInterface(new Bridge(),"Device");
        try(InputStream in=getAssets().open("index.html");ByteArrayOutputStream out=new ByteArrayOutputStream()){
            byte[] buf=new byte[8192];int n;while((n=in.read(buf))!=-1)out.write(buf,0,n);
            web.loadDataWithBaseURL("https://study.invalid/",out.toString("UTF-8"),"text/html","UTF-8",null);
        }catch(IOException e){throw new IllegalStateException(e);}
    }
    private void back(){if(web==null){moveTaskToBack(true);return;}web.evaluateJavascript("window.backPage && backPage()",x->{if(!"true".equals(x))moveTaskToBack(true);});}
    @Override public void onBackPressed(){back();}
    @Override protected void onResume(){super.onResume();if(simple){fallbackView(cause);return;}if(!loaded||web==null)return;web.evaluateJavascript("window.refresh && refresh()",null);}
    @Override protected void onDestroy(){ui.removeCallbacksAndMessages(null);if(web!=null){if(web.getParent() instanceof ViewGroup)((ViewGroup)web.getParent()).removeView(web);web.destroy();}super.onDestroy();}
    private void consent(){
        new AlertDialog.Builder(this).setTitle("Enable optional app pause?")
          .setMessage("Still Study uses Android AccessibilityService to check which app opens when a window changes, including in the background. It keeps the latest app ID in memory to match your rules. During your sessions, it shows a pause screen for covered apps. Your selections stay on this device. No screen content is read and no data is shared. Decline to use timers only. You can turn this off in Accessibility settings at any time.")
          .setNegativeButton("Decline",null)
          .setPositiveButton("Agree and open Settings",(d,i)->{
             getSharedPreferences("still",0).edit().putBoolean("consent",true).apply();
             open(Settings.ACTION_ACCESSIBILITY_SETTINGS);
          }).show();
    }
    private void open(String action){
        try{startActivity(new Intent(action));}catch(Exception e){Toast.makeText(this,"Open Android Settings manually.",Toast.LENGTH_LONG).show();}
    }
    public final class Bridge {
        @JavascriptInterface public void loaded(){ui.post(()->{loaded=true;ui.removeCallbacks(timeout);});}
        @JavascriptInterface public void fallback(String reason){ui.post(()->fallbackView(reason));}
        @JavascriptInterface public String call(String cmd,String raw){
            synchronized(Store.class){
                try{
                    Store s=new Store(MainActivity.this);JSONObject x=new JSONObject(raw);
                    switch(cmd){
                        case "apps":
                            JSONArray labels=new JSONArray();PackageManager pm=getPackageManager();
                            Set<String> seen=new HashSet<>();
                            for(ResolveInfo app:pm.queryIntentActivities(Store.launcher(Intent.CATEGORY_LAUNCHER),0)){
                                String pkg=app.activityInfo.packageName;
                                if(!seen.add(pkg)||Store.safe(MainActivity.this,pkg))continue;
                                labels.put(new JSONObject().put("name",app.loadLabel(pm).toString()).put("id",pkg)
                                    .put("system",(app.activityInfo.applicationInfo.flags&ApplicationInfo.FLAG_SYSTEM)!=0));
                            }
                            return new JSONObject().put("apps",labels).toString();
                        case "access":runOnUiThread(MainActivity.this::consent);break;
                        case "disable":
                            // Privacy takes priority. Consent can always be withdrawn without editing a strict plan.
                            if(!s.locked())s.stopAll();
                            s.prefs.edit().putBoolean("consent",false).commit();s.ready=false;
                            runOnUiThread(()->open(Settings.ACTION_ACCESSIBILITY_SETTINGS));break;
                        case "quiet":runOnUiThread(()->open(Settings.ACTION_SOUND_SETTINGS));break;
                        case "settings":s.prefs.edit().putString("settings",raw).commit();break;
                        case "history":s.prefs.edit().putBoolean("history",x.getBoolean("on")).commit();break;
                        case "clear":s.log=new JSONArray();break;
                        case "alerts":
                            boolean on=x.getBoolean("on");s.prefs.edit().putBoolean("alerts",on).commit();
                            if(on&&Build.VERSION.SDK_INT>=33)runOnUiThread(()->requestPermissions(new String[]{android.Manifest.permission.POST_NOTIFICATIONS},4));
                            break;
                        case "save":
                            Store.Entry entry=new Store.Entry(x);
                            if(s.active!=null&&entry.id.equals(s.active.plan.id)&&!x.optBoolean("extend"))throw new IllegalArgumentException("End this session before editing.");
                            s.add(entry);break;
                        case "remove":s.requireEditable(x.optString("id"));s.plans.removeIf(e->e.id.equals(x.optString("id")));s.scan();break;
                        case "end":s.end();break;
                        case "stop":s.stopAll();break;
                        case "state":break;
                        default:throw new IllegalArgumentException("Unknown command");
                    }
                    s.persist();if(!cmd.equals("state"))FocusService.recheck();
                    return s.info().toString();
                }catch(Exception e){return "{\"error\":"+JSONObject.quote(e instanceof IllegalArgumentException?e.getMessage():"Unable to save changes. Review your settings.")+"}";}
            }
        }
    }
}
