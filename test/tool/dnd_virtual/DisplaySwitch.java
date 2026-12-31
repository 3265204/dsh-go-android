package dsh.fixture;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.os.SystemClock;
import java.io.*;

/** Run against the installed APK's real self-ADB peer, only on the disposable test emulator. */
public final class DisplaySwitch extends FixturePeer {
    private static final String A = "dsh.fixture.notes", B = "dsh.fixture.editor";
    private static final String SINGLE = "dsh.fixture.single";
    private final BufferedReader control = new BufferedReader(new InputStreamReader(System.in));
    private final int uidA, uidB, uidSingle, cycles;
    private final String orientation;
    private final boolean coordinates;
    private int display = -1;

    private DisplaySwitch(Process peer, String[] args) throws IOException {
        super(peer);
        uidA = Integer.parseInt(args[0]);
        uidB = Integer.parseInt(args[1]);
        uidSingle = Integer.parseInt(args[2]);
        orientation = args[3];
        cycles = Integer.parseInt(args[4]);
        require(cycles >= 1 && cycles <= 10, "cycle count");
        require("element".equals(args[5]) || "coordinate".equals(args[5]), "tap type");
        coordinates = "coordinate".equals(args[5]);
    }

    private Bundle request(String op, String pkg) {
        Bundle body = new Bundle();
        body.putString("op", op);
        if (!op.equals("destroy")) {
            body.putString("owner", owner);
            body.putInt("ownerScopeVersion", 1);
        }
        if (pkg != null) {
            body.putString("pkg", pkg);
            body.putInt("targetUid", pkg.equals(A) ? uidA : pkg.equals(B) ? uidB : uidSingle);
            body.putInt("targetIdentityVersion", 1);
            body.putBoolean("localVisual", true);
        }
        return body;
    }

    private Bundle verified(Bundle request) throws IOException {
        long start = SystemClock.elapsedRealtime();
        Bundle result = exchange(request);
        String pkg = request.getString("pkg");
        if (!result.getBoolean("ok")) {
            throw new AssertionError(request.getString("op") + "/" + result.getString("error")
                    + " nodes=" + result.getInt("n", -1) + " complete=" + result.getBoolean("treeComplete")
                    + " attempted=" + result.getBoolean("actionAttempted"));
        }
        if (display == -1) display = result.getInt("displayId");
        require(display > 0 && result.getInt("displayId") == display, "different display");
        require(pkg.equals(result.getString("pkg")) && result.getInt("targetUid") == request.getInt("targetUid"), "identity");
        System.out.println("DSH " + request.getString("op") + " " + (A.equals(pkg) ? "A " : "B ") +
                (SystemClock.elapsedRealtime() - start) + "ms");
        return result;
    }

    private Bundle launchRequest(String pkg) {
        Bundle body = request("launch", pkg);
        body.putInt("releaseReceipt", 1);
        body.putString("viewportPreset", orientation);
        body.putInt("shortSide", 720);
        body.putBoolean("image", true);
        if (display > 0) body.putBoolean("existingDisplayOnly", true);
        return body;
    }

    private void open(String pkg, int count) throws IOException {
        Bundle result = verified(launchRequest(pkg));
        require(result.getBoolean("independentLock") && result.getInt("backgroundOpenEvidenceVersion") == 1,
                "independent virtual display not confirmed");
        checkFrame(result, pkg, count);
    }

    private Bundle read(String pkg, int count) throws IOException {
        Bundle body = request("observe", pkg);
        body.putString("openedPkg", pkg);
        body.putBoolean("image", true);
        body.putInt("backgroundCoordinates", 1);
        Bundle result = verified(body);
        checkFrame(result, pkg, count);
        return result;
    }

    private void checkFrame(Bundle result, String pkg, int count) {
        String[] labels = result.getStringArray("label");
        String expected = (pkg.equals(A) ? "Notes " : "Editor ") + count;
        require(labels != null && labels.length == 1 && expected.equals(labels[0]),
                "counter or window, nodes=" + result.getInt("n", -1) + " complete=" + result.getBoolean("treeComplete"));
        byte[] frame = result.getByteArray("imageBytes");
        require(frame != null && !result.getBoolean("secure") && !result.getBoolean("frameNotReady"), "no frame");
        Bitmap bitmap = BitmapFactory.decodeByteArray(frame, 0, frame.length);
        require(bitmap != null, "JPEG");
        try {
            boolean portrait = orientation.equals("portrait");
            require(bitmap.getWidth() == (portrait ? 720 : 1600) && bitmap.getHeight() == (portrait ? 1600 : 720), "viewport");
            int colour = bitmap.getPixel(bitmap.getWidth() / 6, bitmap.getHeight() / 3);
            int blue = Color.blue(colour), green = Color.green(colour);
            require(pkg.equals(A) ? blue > green + 10 : green > blue + 10, "stale frame");
        } finally {
            bitmap.recycle();
        }
    }

    private Bundle coordinate(String pkg, Bundle current) {
        require(current.getInt("backgroundCoordinates") == 1, "coordinate receipt missing");
        Bundle tap = request("coordinate", pkg);
        tap.remove("localVisual");
        tap.putInt("backgroundCoordinates", 1);
        tap.putString("coordinateObservation", current.getString("coordinateObservation"));
        tap.putString("gesture", "tap");
        tap.putInt("x", current.getInt("coordinateWidth") / 2);
        tap.putInt("y", current.getInt("coordinateHeight") / 2);
        return tap;
    }

    private void click(String pkg, int previous) throws IOException {
        Bundle current = read(pkg, previous);
        Bundle tap = coordinates ? coordinate(pkg, current) : request("tap", pkg);
        if (!coordinates) {
            tap.putString("openedPkg", pkg);
            tap.putInt("element", 1);
            tap.putString("expectRole", current.getStringArray("role")[0]);
            tap.putString("expectLabel", current.getStringArray("label")[0]);
        }
        verified(tap);
        read(pkg, previous + 1);
    }

    private void checkpoint(String stage) throws IOException {
        System.out.println("DSH CHECK " + stage + " " + display);
        System.out.flush();
        require("ok".equals(control.readLine()), "emulator state");
    }

    private void check() throws IOException {
        try {
            open(A, 0);
            Bundle first = read(A, 0);
            if (coordinates) {
                checkpoint("replace");
                Bundle rejected = exchange(coordinate(A, first));
                require(!rejected.getBoolean("ok") && "targetChanged".equals(rejected.getString("error"))
                        && !rejected.getBoolean("actionAttempted", true) && !rejected.containsKey("imageBytes"),
                        "old coordinates accepted on a replacement window");
                read(A, 0);
                System.out.println("DSH replacement rejected before input");
            }
            checkpoint("lock");
            Bundle single = exchange(launchRequest(SINGLE));
            require(!single.getBoolean("ok") && "targetOnOtherDisplay".equals(single.getString("error"))
                    && !single.getBoolean("actionAttempted", true) && !single.containsKey("imageBytes"),
                    "singleTask from main display");
            System.out.println("DSH primary singleton left untouched");
            click(A, 0);
            for (int i = 0; i < cycles; i++) {
                open(B, i);
                Bundle stale = request("observe", A);
                stale.putBoolean("image", true);
                Bundle denial = exchange(stale);
                require(!denial.getBoolean("ok") && "locked".equals(denial.getString("error")) &&
                        !denial.containsKey("imageBytes"), "stale read");
                click(B, i);
                checkpoint("editor");
                open(A, i + 1);
                click(A, i + 1);
                checkpoint("notes");
            }
        } finally {
            Bundle end = request("release", null);
            end.putInt("releaseReceipt", 1);
            Bundle receipt = exchange(end);
            require(receipt.getBoolean("ok") && receipt.getBoolean("taskScopeEmpty"), "release");
        }
        require(exchange(request("destroy", null)).getBoolean("ok"), "shutdown");
    }

    public static void main(String[] args) throws Exception {
        require(Build.MODEL.startsWith("sdk_gphone") && args.length == 6, "test AVD only");
        Process peer = startPeer();
        try {
            new DisplaySwitch(peer, args).check();
            System.out.println("DSH PASS");
        } catch (AssertionError failure) {
            System.out.println("DSH FAIL " + failure.getMessage());
            throw failure;
        } finally {
            peer.getOutputStream().close();
            peer.destroy();
        }
    }
}
