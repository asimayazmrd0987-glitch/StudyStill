package study.still.focus;

import android.app.*;
import android.content.*;
import android.content.pm.*;
import android.graphics.Typeface;
import android.os.*;
import android.provider.Settings;
import android.text.*;
import android.view.*;
import android.widget.*;
import java.util.*;

public final class HomeActivity extends Activity {
    private static final int INK=0xff123f36, PAPER=0xfffaf8f0;
    private final ArrayList<Item> items=new ArrayList<>(), visible=new ArrayList<>();
    private EditText search;
    private TextView status;
    private BaseAdapter adapter;
    private AlertDialog pause;
    private final Handler handler=new Handler(Looper.getMainLooper());
    private int dp(int size){return Math.round(size*getResources().getDisplayMetrics().density);}
    private String time(long end){return android.text.format.DateFormat.getTimeFormat(this).format(new Date(end));}
    private static final class Item {
        final ResolveInfo info;
        final String name, pkg;
        Item(ResolveInfo a,PackageManager pm){
            info=a;pkg=a.activityInfo.packageName;name=a.loadLabel(pm).toString();
        }
    }
    private TextView text(String label,int size){
        TextView v=new TextView(this);
        v.setText(label);v.setTextColor(INK);v.setTextSize(size);
        v.setPadding(dp(12),dp(6),dp(12),dp(6));
        return v;
    }
    private void button(LinearLayout bar,String label,Intent target){
        Button b=new Button(this);
        b.setText(label);b.setAllCaps(false);b.setTextColor(INK);
        b.setOnClickListener(v->launch(target));
        bar.addView(b,new LinearLayout.LayoutParams(0,-2,1));
    }
    private void launch(Intent intent){
        try{startActivity(intent);}
        catch(RuntimeException e){Toast.makeText(this,"Unable to open. Check Android Settings.",Toast.LENGTH_SHORT).show();}
    }
    @Override protected void onCreate(Bundle saved){
        super.onCreate(saved);
        LinearLayout root=new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);root.setBackgroundColor(PAPER);
        root.setPadding(dp(12),dp(14),dp(12),dp(8));
        if(Build.VERSION.SDK_INT>=30){
            getWindow().setDecorFitsSystemWindows(false);
            root.setOnApplyWindowInsetsListener((v,in)->{
                android.graphics.Insets i=in.getInsets(WindowInsets.Type.systemBars()|WindowInsets.Type.ime()|WindowInsets.Type.displayCutout());
                v.setPadding(dp(12)+i.left,dp(12)+i.top,dp(12)+i.right,dp(8)+i.bottom);
                return WindowInsets.CONSUMED;
            });
        }
        TextView title=text("Still Study Home",28);title.setTypeface(Typeface.SERIF);
        root.addView(title);root.addView(status=text("",15));
        LinearLayout bar=new LinearLayout(this);
        button(bar,"Focus",new Intent(this,MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK|Intent.FLAG_ACTIVITY_CLEAR_TOP));
        button(bar,"Phone",new Intent(Intent.ACTION_DIAL));
        button(bar,"Settings",new Intent(Settings.ACTION_SETTINGS));
        root.addView(bar);
        search=new EditText(this);search.setHint("Search apps");search.setSingleLine(true);
        root.addView(search);
        ListView list=new ListView(this);
        adapter=new BaseAdapter(){
            public int getCount(){return visible.size();}
            public Item getItem(int pos){return visible.get(pos);}
            public long getItemId(int pos){return pos;}
            public View getView(int pos,View row,ViewGroup parent){
                Item app=getItem(pos);
                TextView v=row==null?text("",18):(TextView)row;
                v.setMinHeight(dp(60));v.setGravity(Gravity.CENTER_VERTICAL);v.setText(app.name);
                android.graphics.drawable.Drawable image=app.info.loadIcon(getPackageManager());
                if(image!=null)image.setBounds(0,0,dp(34),dp(34));
                v.setCompoundDrawablesRelative(image,null,null,null);v.setCompoundDrawablePadding(dp(16));
                return v;
            }
        };
        list.setAdapter(adapter);list.setOnItemClickListener((p,v,i,l)->choose(visible.get(i)));
        root.addView(list,new LinearLayout.LayoutParams(-1,0,1));
        search.addTextChangedListener(new TextWatcher(){
            public void beforeTextChanged(CharSequence s,int a,int b,int c){}
            public void onTextChanged(CharSequence s,int a,int b,int c){}
            public void afterTextChanged(Editable s){filter();}
        });
        setContentView(root);
    }
    private void filter(){
        String q=search.getText().toString().trim().toLowerCase(Locale.getDefault());
        visible.clear();
        for(Item a:items)if(a.name.toLowerCase(Locale.getDefault()).contains(q))visible.add(a);
        adapter.notifyDataSetChanged();
    }
    private void choose(Item a){
        try{
            Store s=new Store(this);
            if(s.blocks(a.pkg)){
                long end=s.active.end;
                pause=new AlertDialog.Builder(this).setTitle(a.name+" is paused")
                    .setMessage("Paused in Still Study Home until "+time(end)+". "+
                        (s.locked()?"Strict focus ends automatically.":"You can manage this session in Focus."))
                    .setPositiveButton("Back to apps",null).show();
                update();
                return;
            }
        }catch(Exception e){
            Toast.makeText(this,"Schedule unavailable. Opening normally.",Toast.LENGTH_SHORT).show();
        }
        launch(Store.launcher(Intent.CATEGORY_LAUNCHER)
                .setClassName(a.pkg,a.info.activityInfo.name)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK|Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED));
    }
    private final Runnable tick=this::update;
    private void update(){
        handler.removeCallbacks(tick);
        try{
            Store s=new Store(this);
            if(pause!=null&&pause.isShowing()&&s.active==null)pause.dismiss();
            status.setText(s.active==null?"Choose Focus to plan a session":
                (((Store.Entry)s.active.plan).mode.equals("timer")?"Timer":s.locked()?"Strict focus":"Focus")+" until "+time(s.active.end));
            if(s.next!=Long.MAX_VALUE)handler.postDelayed(tick,Math.max(250,Math.min(60000,s.next-s.now+20)));
        }catch(Exception e){status.setText("Schedule unavailable");}
    }
    @Override protected void onResume(){
        super.onResume();
        PackageManager pm=getPackageManager();
        items.clear();
        for(ResolveInfo r:pm.queryIntentActivities(Store.launcher(Intent.CATEGORY_LAUNCHER),0))
            if(r.activityInfo.exported&&!getPackageName().equals(r.activityInfo.packageName))items.add(new Item(r,pm));
        items.sort((a,b)->a.name.compareToIgnoreCase(b.name));filter();update();
    }
    @Override protected void onNewIntent(Intent intent){
        super.onNewIntent(intent);search.setText("");if(pause!=null)pause.dismiss();
    }
    @Override protected void onPause(){handler.removeCallbacks(tick);super.onPause();}
}
