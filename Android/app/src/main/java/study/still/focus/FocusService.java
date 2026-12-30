package study.still.focus;
import android.accessibilityservice.AccessibilityService;
import android.content.*;
import android.view.accessibility.AccessibilityEvent;
import android.os.*;
import android.app.KeyguardManager;
import java.lang.ref.WeakReference;

public final class FocusService extends AccessibilityService {
    private static volatile WeakReference<FocusService> current=new WeakReference<>(null);
    static boolean connected(){return current.get()!=null;}
    private String foreground;
    private final Handler handler=new Handler(Looper.getMainLooper());
    private final Runnable update=this::check;
    public static void recheck(){
        FocusService service=current.get();
        if(service!=null)service.handler.post(service.update);
    }
    @Override protected void onServiceConnected(){current=new WeakReference<>(this);check();}
    @Override public void onAccessibilityEvent(AccessibilityEvent event){
        if(event.getEventType()!=AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED||event.getPackageName()==null)return;
        if(!getSharedPreferences("still",0).getBoolean("consent",false)){foreground=null;return;}
        foreground=event.getPackageName().toString();
        check();
    }
    private void check(){
        handler.removeCallbacks(update);
        synchronized(Store.class){
            try{
                if(!getSharedPreferences("still",0).getBoolean("consent",false)){foreground=null;return;}
                Store s=new Store(this);
                if(s.next!=Long.MAX_VALUE)handler.postDelayed(update,Math.max(100,s.next-s.now+50));
                if(foreground==null || !getSystemService(PowerManager.class).isInteractive()
                    ||getSystemService(KeyguardManager.class).isKeyguardLocked()||!s.blocks(foreground))return;
                String blocked=foreground;
                foreground=null;
                startActivity(new Intent(this,PauseActivity.class).putExtra("blocked",blocked).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK|Intent.FLAG_ACTIVITY_CLEAR_TOP));
            }catch(Exception ignored){foreground=null;}
        }
    }
    @Override public void onInterrupt(){foreground=null;}
    private void disconnect(){
        foreground=null;
        handler.removeCallbacks(update);
        if(current.get()==this)current.clear();
    }
    @Override public boolean onUnbind(Intent intent){disconnect();return super.onUnbind(intent);}
    @Override public void onDestroy(){disconnect();super.onDestroy();}
}
