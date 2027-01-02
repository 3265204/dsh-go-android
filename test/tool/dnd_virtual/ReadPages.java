package dsh.fixture;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.os.Bundle;
import android.os.Parcel;
import android.os.SystemClock;
import java.io.*;

/** Only synthetic read-only requests. No input, main-screen activity or device power changes. */
public final class ReadPages extends FixturePeer {
    private int display = -1;
    private final DataOutputStream output;

    private ReadPages(Process peer, OutputStream output) throws IOException {
        super(peer);
        this.output = new DataOutputStream(output);
    }

    private Bundle scoped(String op) {
        Bundle body = new Bundle();
        body.putString("owner", owner);
        body.putInt("ownerScopeVersion", 1);
        body.putString("op", op);
        return body;
    }

    private static boolean matches(byte[] jpeg, int index) {
        if (jpeg == null) return false;
        Bitmap bitmap = BitmapFactory.decodeByteArray(jpeg, 0, jpeg.length);
        require(bitmap != null, "decode");
        try {
            int expected = PageActivity.COLORS[index];
            int colour = bitmap.getPixel(bitmap.getWidth() / 5, bitmap.getHeight() / 3);
            return Math.abs(Color.red(expected) - Color.red(colour)) <= 6 &&
                    Math.abs(Color.green(expected) - Color.green(colour)) <= 6 &&
                    Math.abs(Color.blue(expected) - Color.blue(colour)) <= 6;
        } finally {
            bitmap.recycle();
        }
    }

    private void save(int index, Bundle result) throws IOException {
        Parcel parcel = Parcel.obtain();
        try {
            parcel.writeBundle(result);
            byte[] bytes = parcel.marshall();
            output.writeInt(index);
            output.writeInt(bytes.length);
            output.write(bytes);
        } finally { parcel.recycle(); }
    }

    private void check(int index, int uid, String orientation, int samples) throws Exception {
        String app = PageActivity.APPS[index];
        boolean saved = false;
        for (int pass = 0; pass <= samples; pass++) {
            Bundle body = scoped(pass == 0 ? "launch" : "observe");
            body.putString("pkg", app);
            body.putInt("targetUid", uid);
            body.putInt("targetIdentityVersion", 1);
            body.putBoolean("localVisual", true);
            body.putBoolean("image", pass != 0);
            if (pass == 0) {
                body.putInt("releaseReceipt", 1);
                body.putString("viewportPreset", orientation);
                body.putInt("shortSide", 720);
                if (display > 0) body.putBoolean("existingDisplayOnly", true);
            } else {
                body.putString("openedPkg", app);
                body.putInt("backgroundCoordinates", 1);
            }
            long start = SystemClock.elapsedRealtime();
            Bundle result = exchange(body);
            long elapsed = SystemClock.elapsedRealtime() - start;
            if (!result.getBoolean("ok")) {
                String code = result.getString("error", "unknown");
                require(code.matches("[A-Za-z0-9_]{1,60}"), "unexpected fault");
                System.out.println("PAGE error " + index + " " + pass + " " + code + " " + elapsed);
                if (pass == 0) throw new AssertionError("launch failed");
                continue;
            }
            if (display < 0) display = result.getInt("displayId");
            require(display > 0 && result.getInt("displayId") == display, "display");
            require(app.equals(result.getString("pkg")) && uid == result.getInt("targetUid"), "identity");
            if (pass == 0) {
                require(result.getBoolean("independentLock"), "independent display unavailable");
                require(result.getInt("backgroundOpenEvidenceVersion") == 1, "launch evidence");
            }
            byte[] jpeg = result.getByteArray("imageBytes");
            boolean match = matches(jpeg, index);
            boolean ready = match && !result.getBoolean("secure") && result.getBoolean("treeComplete")
                    && result.getBoolean("coordinateScopeKnown") && result.getInt("backgroundCoordinates") == 1
                    && app.equals(result.getString("foregroundPkg")) && !result.getBoolean("imageOmitted");
            System.out.println("PAGE sample " + index + " " + pass + " " + elapsed +
                    " nodes=" + result.getInt("n", -1) + " poor=" + result.getBoolean("poorTree") +
                    " tree=" + result.getBoolean("treeComplete") + " image=" + (jpeg != null) +
                    " match=" + match + " scope=" + result.getBoolean("coordinateScopeKnown") +
                    " secure=" + result.getBoolean("secure") + " coordinates=" + result.getInt("backgroundCoordinates") +
                    " foreground=" + app.equals(result.getString("foregroundPkg")) + " ready=" + ready);
            // Keep one verified test receipt per page in the isolated debug app's private directory.
            if (ready && !saved) {
                save(index, result);
                saved = true;
            }
        }
    }

    private void run(String[] args) throws Exception {
        try {
            int samples = Integer.parseInt(args[1]);
            require(samples >= 2 && samples <= 20, "sample count");
            for (int i = 0; i < PageActivity.APPS.length; i++)
                check(i, Integer.parseInt(args[i + 2]), args[0], samples);
        } finally {
            Bundle end = scoped("release");
            end.putInt("releaseReceipt", 1);
            Bundle receipt = exchange(end);
            if (!receipt.getBoolean("ok")) {
                String code = receipt.getString("error", "unknown");
                require(code.matches("[A-Za-z0-9_]{1,60}"), "unexpected release fault");
                System.out.println("PAGE release_error " + code);
            }
            require(receipt.getBoolean("ok") && receipt.getBoolean("taskScopeEmpty"), "release");
            System.out.println("PAGE released " + display);
        }
        Bundle destroy = new Bundle();
        destroy.putString("op", "destroy");
        require(exchange(destroy).getBoolean("ok"), "shutdown");
    }

    public static void main(String[] args) throws Exception {
        require(args.length == PageActivity.APPS.length + 2 &&
                ("portrait".equals(args[0]) || "landscape".equals(args[0])), "page test");
        Process peer = startPeer();
        Process sink = null;
        try {
            sink = new ProcessBuilder("/system/bin/run-as", "app.littlefish.android.test", "/system/bin/sh",
                    "-c", "umask 077; set -C; cat > dnd-pages-" + args[0] + ".bin").start();
            try (OutputStream stream = sink.getOutputStream()) {
                new ReadPages(peer, stream).run(args);
            }
            require(sink.waitFor() == 0, "test storage");
            System.out.println("PAGE complete");
        } catch (AssertionError failure) {
            System.out.println("PAGE fail " + failure.getMessage());
            throw failure;
        } finally {
            if (sink != null) sink.destroy();
            peer.getOutputStream().close();
            peer.destroy();
        }
    }
}
