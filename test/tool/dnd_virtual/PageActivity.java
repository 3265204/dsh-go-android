package dsh.fixture;

import android.app.Activity;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.os.Bundle;
import android.view.Display;
import android.view.Gravity;
import android.view.View;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import android.widget.TextView;

/** Four synthetic pages. Never draw a test window on the phone's main display. */
public final class PageActivity extends Activity {
    static final String[] APPS = {"dsh.fixture.readable", "dsh.fixture.canvas", "dsh.fixture.mixed", "dsh.fixture.late"};
    static final int[] COLORS = {0xff264264, 0xff26513e, 0xff572b41, 0xff49366c};
    static final String TITLE = "Open Camera";
    static final String SUBTITLE = "系统更新";

    private TextView text(String value, int size) {
        TextView view = new TextView(this);
        view.setTextColor(Color.WHITE);
        view.setTextSize(android.util.TypedValue.COMPLEX_UNIT_PX, size);
        view.setGravity(Gravity.CENTER);
        view.setText(value);
        return view;
    }

    @Override protected void onCreate(Bundle state) {
        super.onCreate(state);
        final int index = java.util.Arrays.asList(APPS).indexOf(getPackageName());
        if (index < 0 || getDisplay() == null || getDisplay().getDisplayId() <= Display.DEFAULT_DISPLAY) {
            finishAndRemoveTask();
            return;
        }
        FrameLayout root = new FrameLayout(this);
        root.setBackgroundColor(Color.WHITE);
        if (index != 1) {
            LinearLayout bar = new LinearLayout(this);
            for (String label : new String[]{"Home", "Files", "View", "Tools", "Help"}) {
                bar.addView(text(label, 26), new LinearLayout.LayoutParams(0, 96, 1));
            }
            bar.setBackgroundColor(0xff152339);
            root.addView(bar, new FrameLayout.LayoutParams(-1, 96, Gravity.BOTTOM));
        }
        View body;
        if (index == 0) {
            LinearLayout nativeText = new LinearLayout(this);
            nativeText.setOrientation(LinearLayout.VERTICAL);
            nativeText.setGravity(Gravity.CENTER);
            nativeText.addView(text(TITLE, 46));
            nativeText.addView(text(SUBTITLE, 42));
            body = nativeText;
        } else {
            body = new View(this) {
                private final Paint ink = new Paint(Paint.ANTI_ALIAS_FLAG);
                @Override protected void onDraw(Canvas canvas) {
                    ink.setColor(Color.WHITE);
                    ink.setTextAlign(Paint.Align.CENTER);
                    ink.setTextSize(46);
                    canvas.drawText(TITLE, getWidth() / 2f, getHeight() / 2f - 20, ink);
                    ink.setTextSize(42);
                    canvas.drawText(SUBTITLE, getWidth() / 2f, getHeight() / 2f + 58, ink);
                }
            };
        }
        body.setBackgroundColor(COLORS[index]);
        Runnable mount = () -> {
            if (isFinishing() || isDestroyed()) return;
            FrameLayout.LayoutParams params = new FrameLayout.LayoutParams(-1, -1);
            params.bottomMargin = index == 1 ? 0 : 96;
            root.addView(body, 0, params);
        };
        setContentView(root);
        if (index == 3) root.postDelayed(mount, 1600); else mount.run();
    }
}
