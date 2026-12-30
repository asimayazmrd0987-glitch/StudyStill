#!/bin/bash
# Build disposable launcher apps for input checks in the emulators.
set -euo pipefail
sdk="$ANDROID_HOME/platforms/android-35/android.jar"
export PATH="$ANDROID_HOME/build-tools/35.0.0:$PATH"
tmp=$(mktemp -d)
cd "$tmp"
keytool -genkeypair -keystore probes.p12 -storepass android -keyalg RSA -alias probe -dname CN=EmulatorTest -validity 7
cat > Probe.java <<'JAVA'
package test.touch;
import android.app.Activity;
import android.widget.TextView;
import android.graphics.Color;
import android.view.Gravity;
public final class Probe extends Activity {
  int taps=0;
  public void onCreate(android.os.Bundle b){
    super.onCreate(b);
    TextView t=new TextView(this);
    t.setTextColor(Color.BLACK);
    t.setBackgroundColor(Color.rgb(250,210,170));
    t.setTextSize(28);
    t.setGravity(Gravity.CENTER);
    String label=getPackageName();
    t.setText(label+" 0");
    t.setOnClickListener(v->{
      t.setText(label+" "+(++taps));
      android.util.Log.i("ProbeTap",label+" tap "+taps);
    });
    setContentView(t);
    android.util.Log.i("ProbeReady",label+" ready");
  }
}
JAVA
javac -source 8 -target 8 -classpath "$sdk" -d . Probe.java
d8 --min-api 26 --lib "$sdk" --output . test/touch/Probe.class
for id in alpha beta control; do
  cat > AndroidManifest.xml <<XML
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="test.touch.$id">
 <uses-sdk android:minSdkVersion="26" android:targetSdkVersion="35"/>
 <application android:label="AAA $id" android:theme="@android:style/Theme.Material.Light.NoActionBar">
  <activity android:name="test.touch.Probe" android:exported="true">
   <intent-filter><action android:name="android.intent.action.MAIN"/><category android:name="android.intent.category.LAUNCHER"/></intent-filter>
  </activity>
 </application>
</manifest>
XML
  aapt2 link -I "$sdk" --manifest AndroidManifest.xml -o "$id.apk"
  zip -q "$id.apk" classes.dex
  apksigner sign --ks probes.p12 --ks-pass pass:android "$id.apk"
  adb install "$id.apk"
done
