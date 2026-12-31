package dsh.fixture;

import android.app.Activity;
import android.os.Bundle;
import android.widget.Button;

/** Each APK and each activity instance keeps a separate counter. */
public final class SampleActivity extends Activity {
    private int count;

    @Override protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        boolean notes = getPackageName().equals("dsh.fixture.notes");
        String prefix = notes ? "Notes " : getPackageName().equals("dsh.fixture.editor") ? "Editor " : "Single ";
        Button button = new Button(this);
        button.setAllCaps(false);
        button.setTextSize(32);
        button.setTextColor(0xffffffff);
        button.setBackgroundColor(notes ? 0xff283753 : 0xff415430);
        button.setText(prefix + count);
        button.setOnClickListener(v -> button.setText(prefix + (++count)));
        setContentView(button);
    }
}
