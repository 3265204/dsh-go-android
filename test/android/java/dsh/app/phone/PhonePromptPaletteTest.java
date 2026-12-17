package dsh.app.phone;

import org.junit.Test;
import static org.junit.Assert.*;

public final class PhonePromptPaletteTest {
    private static PhonePromptPalette palette(String encoded, boolean night) {
        return PhonePromptPalette.Companion.resolve(encoded, night);
    }

    @Test public void usesAppBrightnessInsteadOfSystemAndKeepsAReadablePalette() {
        String green = "ff23251dffe3e3d9ffbbd184ff263500";
        PhonePromptPalette dark = palette(green, false);
        assertEquals(new PhonePromptPalette(0xff23251d, 0xffe3e3d9, 0xffbbd184, 0xff263500), dark);
        assertEquals(dark, palette(green, true));
    }

    @Test public void missingCorruptOrTransparentPrefsUseTheOpaqueFallback() {
        for (boolean night : new boolean[]{true, false}) {
            PhonePromptPalette fallback = palette(null, night);
            assertEquals(fallback, palette("ff", night));
            assertEquals(fallback, palette("gg23251dffe3e3d9ffbbd184ff263500", night));
            assertEquals(fallback, palette("0023251dffe3e3d9ffbbd184ff263500", night));
            assertEquals(255, fallback.getSurface() >>> 24);
            assertNotEquals(fallback.getSurface(), fallback.getInk());
            assertNotEquals(fallback.getAccent(), fallback.getOnAccent());
        }
    }

    @Test public void aPackCannotHideTextOrMakeTheConsentButtonInvisible() {
        PhonePromptPalette hidden = palette("ffffffffffffffffffffffffffffffff", false);
        assertEquals(0xffffffff, hidden.getSurface());
        assertEquals(0xff000000, hidden.getInk());
        assertEquals(0xff000000, hidden.getAccent());
        assertEquals(0xffffffff, hidden.getOnAccent());
    }

    @Test public void reasonsOnlyExposeKnownCategories() {
        assertEquals(ConfirmCause.VERIFY_TARGET, ConfirmCause.Companion.fromRule("verify-target"));
        assertEquals(ConfirmCause.SENSITIVE, ConfirmCause.Companion.fromRule("sensitive:example"));
        assertEquals(ConfirmCause.EVERY_WRITE, ConfirmCause.Companion.fromRule("every-write"));
        assertEquals(ConfirmCause.RETRY, ConfirmCause.Companion.fromRule("retry"));
        assertEquals(ConfirmCause.COORDINATE, ConfirmCause.Companion.fromRule("tap_xy"));
        assertEquals(ConfirmCause.SUBMIT, ConfirmCause.Companion.fromRule("submit"));
        assertNull(ConfirmCause.Companion.fromRule("unrecognized"));
    }
}
