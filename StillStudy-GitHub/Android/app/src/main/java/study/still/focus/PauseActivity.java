package study.still.focus;
import android.app.*;
import android.os.*;
import android.content.*;
import android.widget.*;
import android.view.*;
import android.graphics.Typeface;
import java.util.Date;
public final class PauseActivity extends Activity {
    private Handler handler=new Handler(Looper.getMainLooper());
    private TextView message;
    private String shown;
    private final Runnable refresh=()->check();
    private void check(){
        handler.removeCallbacks(refresh);
        synchronized(Store.class){
            try{
                Store s=new Store(this);
                if(!s.ready||s.active==null||((Store.Entry)s.active.plan).mode.equals("timer")||
                    (shown!=null&&!shown.equals(s.active.key()))){finish();return;}
                shown=s.active.key();
                message.setText("Your session ends at "+android.text.format.DateFormat.getTimeFormat(this).format(new Date(s.active.end))+".");
                handler.postDelayed(refresh,Math.min(3000,s.active.end-s.now+100));
            }catch(Exception e){finish();}
        }
    }
    private void home(){startActivity(Store.launcher(Intent.CATEGORY_HOME).setFlags(Intent.FLAG_ACTIVITY_NEW_TASK));finish();}
    @Override public void onBackPressed(){home();}
    @Override protected void onResume(){super.onResume();check();}
    @Override protected void onPause(){handler.removeCallbacks(refresh);super.onPause();}
    @Override protected void onCreate(Bundle state){
        super.onCreate(state);
        ScrollView scroll=new ScrollView(this);scroll.setFillViewport(true);
        LinearLayout box=new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);box.setGravity(Gravity.CENTER);
        box.setPadding(48,120,48,120);box.setBackgroundColor(0xff143f37);
        scroll.addView(box);
        TextView t=new TextView(this);t.setText("This can wait.");t.setTextSize(34);
        t.setTypeface(Typeface.SERIF);t.setTextColor(0xfff7f5eb);box.addView(t);
        message=new TextView(this);message.setTextSize(17);message.setTextColor(0xffdbebde);
        message.setPadding(0,32,0,64);box.addView(message);
        Button close=new Button(this);close.setText("Return home");close.setOnClickListener(v->home());box.addView(close);
        Button end=new Button(this);end.setText("End session");end.setOnClickListener(v->{
            synchronized(Store.class){try{Store s=new Store(this);if(s.active!=null&&s.active.key().equals(shown)){s.end();s.persist();}}catch(Exception ignored){}}
            finish();
        });box.addView(end);
        if(Build.VERSION.SDK_INT>=33)getOnBackInvokedDispatcher().registerOnBackInvokedCallback(0,this::home);
        setContentView(scroll);
    }
}
