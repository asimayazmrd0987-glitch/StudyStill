package study.still.focus;
import android.content.*;
import android.app.*;

public final class Boundary extends BroadcastReceiver {
    static void arm(Context c,long next){
        AlarmManager alarms=c.getSystemService(AlarmManager.class);
        PendingIntent intent=PendingIntent.getBroadcast(c,4,new Intent(c,Boundary.class),PendingIntent.FLAG_IMMUTABLE);
        if(next==Long.MAX_VALUE)alarms.cancel(intent);
        else alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP,next,intent);
    }
    static void notifyEnd(Context c){
        NotificationManager n=c.getSystemService(NotificationManager.class);
        if(!c.getSharedPreferences("still",0).getBoolean("alerts",false)||!n.areNotificationsEnabled())return;
        n.createNotificationChannel(new NotificationChannel("session","Session endings",NotificationManager.IMPORTANCE_DEFAULT));
        try{n.notify(1,new Notification.Builder(c,"session").setContentTitle("Session finished")
            .setContentText("Take a moment to stretch.").setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentIntent(PendingIntent.getActivity(c,1,new Intent(c,MainActivity.class),PendingIntent.FLAG_IMMUTABLE))
            .setAutoCancel(true).build());}catch(SecurityException ignored){}
    }
    @Override public void onReceive(Context c,Intent i){
        synchronized(Store.class){try{new Store(c).persist();}catch(Exception ignored){}}
        FocusService.recheck();
    }
}
