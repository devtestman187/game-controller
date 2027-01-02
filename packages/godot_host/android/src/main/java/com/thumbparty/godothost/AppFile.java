package com.thumbparty.godothost;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * The text of from_app.json, which the game reads from its user folder, and how it is saved. The form is the one the
 * iPhone's app writes. Plain Java without Android classes, so that tools/tests/godot-keys-test.sh can run it.
 */
public final class AppFile {
    private static final String NAME = "from_app.json";
    private static final int VERSION = 1;

    private AppFile() {}

    /**
     * project64 and key64 are the store's values as the manifest holds them (base64, may be null). What is not known
     * (null or empty) is left out. canCrash is whether this build can send crash reports.
     */
    public static String text(String project64, String key64, Map<String, Object> device, Map<String, Object> app,
            String id, Map<String, Object> battery, boolean canCrash) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("version", VERSION);
        put(out, "project", decoded(project64));
        put(out, "key", decoded(key64));
        out.put("device", known(device));
        out.put("app", known(app));
        put(out, "id", id);
        out.put("can_crash", canCrash);
        if (!battery.isEmpty()) out.put("battery", known(battery));
        StringBuilder json = new StringBuilder();
        append(json, out);
        return json.toString();
    }

    /** Written beside and renamed, so the game never reads half of it. */
    public static void write(File folder, String text) throws IOException {
        File beside = new File(folder, NAME + ".tmp");
        Files.write(beside.toPath(), text.getBytes(StandardCharsets.US_ASCII));
        Files.move(beside.toPath(), new File(folder, NAME).toPath(),
                StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);
    }

    static String decoded(String base64) {
        if (base64 == null) return null;
        try {
            return new String(Base64.getDecoder().decode(base64), StandardCharsets.UTF_8);
        } catch (IllegalArgumentException damaged) {
            // Never named: the text may be most of a key.
            return null;
        }
    }

    private static void put(Map<String, Object> out, String name, Object value) {
        if (value != null && !"".equals(value)) out.put(name, value);
    }

    private static Map<String, Object> known(Map<String, Object> part) {
        Map<String, Object> out = new LinkedHashMap<>();
        for (Map.Entry<String, Object> entry : part.entrySet()) put(out, entry.getKey(), entry.getValue());
        return out;
    }

    /** Maps, texts, whole numbers and booleans. */
    private static void append(StringBuilder json, Object value) {
        if (value instanceof Map) {
            json.append('{');
            String comma = "";
            for (Map.Entry<?, ?> entry : ((Map<?, ?>) value).entrySet()) {
                json.append(comma);
                appendText(json, (String) entry.getKey());
                json.append(':');
                append(json, entry.getValue());
                comma = ",";
            }
            json.append('}');
        } else if (value instanceof String) {
            appendText(json, (String) value);
        } else {
            json.append(value);
        }
    }

    // The game's reader takes printable ASCII only and refuses a NUL, so everything else is escaped and NUL dropped.
    private static void appendText(StringBuilder json, String text) {
        json.append('"');
        for (int i = 0; i < text.length(); i++) {
            char c = text.charAt(i);
            if (c == '"' || c == '\\') {
                json.append('\\').append(c);
            } else if (c >= ' ' && c <= '~') {
                json.append(c);
            } else if (c != 0) {
                String hex = Integer.toHexString(c);
                json.append("\\u").append("0000", hex.length(), 4).append(hex);
            }
        }
        json.append('"');
    }
}
