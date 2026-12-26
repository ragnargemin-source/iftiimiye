set -e
mkdir -p a/app/src/main/java/so/iftiimiye a/app/src/main/res/drawable
cp icon-512.png a/app/src/main/res/drawable/icon.png
cd a
cat > settings.gradle <<'E'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositories { google(); mavenCentral() } }
include ':app'
E
cat > app/build.gradle <<'E'
plugins { id 'com.android.application' version '8.7.3' }
android {
  namespace 'so.iftiimiye'
  compileSdk 35
  defaultConfig { applicationId 'so.iftiimiye'; minSdk 29; targetSdk 34; versionCode 1; versionName '1.0' }
}
E
cat > app/src/main/AndroidManifest.xml <<'E'
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
  <uses-permission android:name="android.permission.INTERNET"/>
  <application android:label="Iftiimiye" android:icon="@drawable/icon"
      android:theme="@android:style/Theme.Material.NoActionBar">
    <activity android:name=".Main" android:exported="true"
        android:configChanges="orientation|screenSize|keyboardHidden">
      <intent-filter>
        <action android:name="android.intent.action.MAIN"/>
        <category android:name="android.intent.category.LAUNCHER"/>
      </intent-filter>
    </activity>
  </application>
</manifest>
E
cat > app/src/main/java/so/iftiimiye/Main.java <<'E'
package so.iftiimiye;
import android.app.Activity;
import android.content.*;
import android.net.Uri;
import android.os.*;
import android.provider.MediaStore;
import android.util.Base64;
import android.webkit.*;
import android.widget.Toast;
import java.io.OutputStream;

public class Main extends Activity {
  WebView w;
  ValueCallback<Uri[]> cb;
  OutputStream out;

  protected void onCreate(Bundle b) {
    super.onCreate(b);
    w = new WebView(this);
    setContentView(w);
    WebSettings s = w.getSettings();
    s.setJavaScriptEnabled(true);
    s.setDomStorageEnabled(true);
    s.setMediaPlaybackRequiresUserGesture(false);
    w.setWebViewClient(new WebViewClient());
    w.addJavascriptInterface(this, "App");
    w.setWebChromeClient(new WebChromeClient() {
      public boolean onShowFileChooser(WebView v, ValueCallback<Uri[]> c, FileChooserParams p) {
        if (cb != null) cb.onReceiveValue(null);
        cb = c;
        startActivityForResult(p.createIntent(), 1);
        return true;
      }
    });
    w.setDownloadListener((url, ua, cd, mime, len) -> w.evaluateJavascript(
      "fetch('" + url + "').then(r=>r.blob()).then(async b=>{App.start(b.type);"
      + "for(let i=0;i<b.size;i+=393216){const u=await new Promise(o=>{const f=new FileReader();"
      + "f.onload=()=>o(f.result);f.readAsDataURL(b.slice(i,i+393216))});"
      + "App.chunk(u.slice(u.indexOf('base64,')+7))}App.done()})", null));
    w.loadUrl("https://ragnargemin-source.github.io/iftiimiye/");
  }

  protected void onActivityResult(int q, int r, Intent d) {
    if (cb == null) return;
    cb.onReceiveValue(WebChromeClient.FileChooserParams.parseResult(r, d));
    cb = null;
  }

  @JavascriptInterface public void start(String type) throws Exception {
    boolean img = type.startsWith("image/"), mp4 = type.contains("mp4");
    ContentValues v = new ContentValues();
    v.put("_display_name", "iftiimiye-" + System.currentTimeMillis() + (img ? ".jpg" : mp4 ? ".mp4" : ".webm"));
    v.put("mime_type", img ? "image/jpeg" : mp4 ? "video/mp4" : "video/webm");
    v.put("relative_path", img ? "Pictures/Iftiimiye" : "Movies/Iftiimiye");
    out = getContentResolver().openOutputStream(getContentResolver().insert(
      img ? MediaStore.Images.Media.EXTERNAL_CONTENT_URI : MediaStore.Video.Media.EXTERNAL_CONTENT_URI, v));
  }

  @JavascriptInterface public void chunk(String s) throws Exception {
    out.write(Base64.decode(s, Base64.DEFAULT));
  }

  @JavascriptInterface public void done() throws Exception {
    out.close();
    runOnUiThread(() -> Toast.makeText(this, "Waa la kaydiyay", Toast.LENGTH_LONG).show());
  }
}
E
gradle assembleDebug --no-daemon
cp app/build/outputs/apk/debug/app-debug.apk ../iftiimiye.apk
cd ..
gh release create "apk-$GITHUB_RUN_NUMBER" iftiimiye.apk --title "Iftiimiye APK $GITHUB_RUN_NUMBER" --notes "APK"
