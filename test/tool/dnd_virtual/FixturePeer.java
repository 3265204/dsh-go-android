package dsh.fixture;

import android.os.Bundle;
import android.os.Parcel;
import java.io.*;
import java.util.UUID;

/** Framed requests for a single temporary test owner. */
abstract class FixturePeer {
    private static final String PEER = "dsh.app.phone.background.PrivilegedDisplayMain";
    final String owner = UUID.randomUUID().toString();
    private final DataInputStream replies;
    private final DataOutputStream requests;

    FixturePeer(Process peer) throws IOException {
        replies = new DataInputStream(peer.getInputStream());
        requests = new DataOutputStream(peer.getOutputStream());
        require(replies.readInt() == 0x44534856, "protocol header");
    }

    static Process startPeer() throws IOException {
        ProcessBuilder start = new ProcessBuilder("/system/bin/app_process", "/system/bin", PEER);
        start.redirectError(new File("/dev/null"));
        return start.start();
    }

    static void require(boolean ok, String reason) {
        if (!ok) throw new AssertionError(reason);
    }

    final Bundle exchange(Bundle body) throws IOException {
        Parcel parcel = Parcel.obtain();
        try {
            parcel.writeBundle(body);
            byte[] bytes = parcel.marshall();
            requests.writeInt(bytes.length);
            requests.write(bytes);
            requests.flush();
        } finally {
            parcel.recycle();
        }
        int size = replies.readInt();
        require(size > 0 && size <= 8 * 1024 * 1024, "reply size");
        byte[] bytes = new byte[size];
        replies.readFully(bytes);
        parcel = Parcel.obtain();
        try {
            parcel.unmarshall(bytes, 0, bytes.length);
            parcel.setDataPosition(0);
            Bundle reply = parcel.readBundle(FixturePeer.class.getClassLoader());
            if (body.containsKey("owner")) {
                require(owner.equals(reply.getString("owner")) && reply.getInt("ownerScopeVersion") == 1, "scope");
            }
            return reply;
        } finally {
            parcel.recycle();
        }
    }
}
