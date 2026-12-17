package dsh.app.phone.a11y;

import java.util.List;
import kotlin.jvm.functions.Function1;
import org.junit.Test;
import static org.junit.Assert.*;

public final class MainVisualEvidenceTest {
    private static final String APP = "example.reader";
    private static final Box SCREEN = new Box(0, 0, 100, 100);
    private static final Box BUTTON = new Box(10, 10, 30, 30);

    private static MainVisualEvidence evidence(String nodePackage, Function1<Integer, Boolean> nativeInWindow,
                                               List<Box> occlusions) {
        UiNode node = new UiNode(2, "android.widget.Button", "Next", null, null, null, BUTTON,
                true, false, false, false, false, false, false, false, true, false, false, false,
                0, null, null, null, null, List.of(), 0, true, true, nodePackage, false);
        UiWindow window = new UiWindow(7, WindowKind.APP, APP, null, SCREEN, node);
        return new MainVisualEvidence(window, SCREEN, true, occlusions, nativeInWindow);
    }

    @Test public void matchingNodeWindowAndPackageAreBothRequiredForThePoint() {
        var known = evidence(APP, ref -> ref == 2, List.of());
        assertNotNull(known.target(20, 20));
        assertNull(known.target(40, 20));
        assertNull(evidence("foreign.widget", ref -> true, List.of()).target(20, 20));
        assertNull(evidence(null, ref -> true, List.of()).target(20, 20));
        assertNull(evidence(APP, ref -> false, List.of()).target(20, 20));
        assertNull(evidence(APP, ref -> true, List.of(new Box(15, 15, 25, 25))).target(20, 20));
    }
}
