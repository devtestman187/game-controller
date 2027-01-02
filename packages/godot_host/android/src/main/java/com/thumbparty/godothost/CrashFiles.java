package com.thumbparty.godothost;

import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * The files crash reports turn on: the game's answers, its script errors, and the crash library's installation id.
 * Plain Java without Android classes, so that tools/tests/godot-crash-test.sh can run it.
 */
public final class CrashFiles {
    /** What every device is called wherever the library wants an id. */
    static final String EVERYBODY = "player";

    private static final String ANSWERS = "data_sharing.json";
    // The newer save goes here first (the game's saved_json.gd).
    private static final String SECOND = ".new";
    private static final String ERRORS = "errors.jsonl";
    // The file the library reads its installation id from; it makes a random one only when there is none.
    private static final String INSTALLATION = "INSTALLATION";
    private static final int MAX_BYTES = 65536;

    private CrashFiles() {}

    /** One of the game's script errors. */
    static final class GameError {
        final String text;
        final String script;
        final int line;

        GameError(String text, String script, int line) {
            this.text = text;
            this.script = script;
            this.line = line;
        }
    }

    /**
     * Whether the game's answers say yes to crash reports. Nothing unclear is a yes: a second file is the newer save
     * and wins, and one that is not a whole save may hold a no that cannot be read, so then nothing counts.
     */
    public static boolean saidYes(File folder) {
        File newest = new File(folder, ANSWERS + SECOND);
        if (!newest.exists()) newest = new File(folder, ANSWERS);
        try {
            if (!newest.isFile() || newest.length() > MAX_BYTES) return false;
            byte[] bytes = Files.readAllBytes(newest.toPath());
            for (byte b : bytes) {
                if (b < 32 || b > 126) return false;
            }
            Map<String, Object> held = object(new String(bytes, StandardCharsets.US_ASCII));
            return held != null && Double.valueOf(1).equals(held.get("version")) && "yes".equals(held.get("crash"));
        } catch (IOException unreadable) {
            return false;
        }
    }

    /** The whole lines of the game's errors. The file is emptied, whether or not they are used. */
    static List<GameError> takeErrors(File folder) {
        List<GameError> out = new ArrayList<>();
        File file = new File(folder, ERRORS);
        if (file.length() == 0) return out;
        try {
            String text = new String(Files.readAllBytes(file.toPath()), StandardCharsets.UTF_8);
            Files.write(file.toPath(), new byte[0]);
            for (String line : text.split("\r?\n")) {
                Map<String, Object> held = object(line);
                if (held == null) continue;
                Object said = held.get("text");
                Object script = held.get("script");
                Object at = held.get("line");
                if (said instanceof String && script instanceof String && at instanceof Double) {
                    out.add(new GameError((String) said, (String) script, ((Double) at).intValue()));
                }
            }
        } catch (IOException unreadable) {
            // Left for the next look.
        }
        return out;
    }

    /** Puts the one constant where the library keeps its installation id, over any random one. */
    public static void noId(File filesDir) {
        File file = new File(filesDir, INSTALLATION);
        try {
            filesDir.mkdirs();
            Files.write(file.toPath(), EVERYBODY.getBytes(StandardCharsets.US_ASCII));
        } catch (IOException failed) {
            // Never stops the app.
        }
    }

    // A small JSON reader: Android's own classes are not there for the test, and nothing else is on the path.

    /** The object the text is, or null when it is anything else or damaged. */
    private static Map<String, Object> object(String text) {
        try {
            int[] at = {0};
            Object value = value(text, at, 0);
            space(text, at);
            if (at[0] != text.length() || !(value instanceof Map)) return null;
            @SuppressWarnings("unchecked")
            Map<String, Object> out = (Map<String, Object>) value;
            return out;
        } catch (RuntimeException damaged) {
            return null;
        }
    }

    private static void space(String text, int[] at) {
        while (at[0] < text.length() && " \t\r\n".indexOf(text.charAt(at[0])) >= 0) at[0]++;
    }

    private static boolean next(String text, int[] at, char wanted) {
        space(text, at);
        if (at[0] >= text.length() || text.charAt(at[0]) != wanted) return false;
        at[0]++;
        return true;
    }

    private static void need(boolean held) {
        if (!held) throw new IllegalArgumentException();
    }

    private static Object value(String text, int[] at, int depth) {
        need(depth < 16);
        if (next(text, at, '{')) {
            Map<String, Object> out = new HashMap<>();
            if (next(text, at, '}')) return out;
            do {
                need(next(text, at, '"'));
                String name = string(text, at);
                need(next(text, at, ':'));
                out.put(name, value(text, at, depth + 1));
            } while (next(text, at, ','));
            need(next(text, at, '}'));
            return out;
        }
        if (next(text, at, '[')) {
            List<Object> out = new ArrayList<>();
            if (next(text, at, ']')) return out;
            do {
                out.add(value(text, at, depth + 1));
            } while (next(text, at, ','));
            need(next(text, at, ']'));
            return out;
        }
        if (next(text, at, '"')) return string(text, at);
        int start = at[0];
        while (at[0] < text.length() && ",}] \t".indexOf(text.charAt(at[0])) < 0) at[0]++;
        String word = text.substring(start, at[0]);
        if (word.equals("true") || word.equals("false")) return Boolean.valueOf(word);
        if (word.equals("null")) return null;
        need(word.matches("-?[0-9]+(\\.[0-9]+)?([eE][+-]?[0-9]+)?"));
        return Double.valueOf(word);
    }

    /** The rest of a string whose opening quote has been read. */
    private static String string(String text, int[] at) {
        StringBuilder out = new StringBuilder();
        for (char c = text.charAt(at[0]++); c != '"'; c = text.charAt(at[0]++)) {
            if (c != '\\') {
                out.append(c);
                continue;
            }
            char escaped = text.charAt(at[0]++);
            if (escaped == 'u') {
                out.append((char) Integer.parseInt(text.substring(at[0], at[0] + 4), 16));
                at[0] += 4;
            } else {
                int known = "\"\\/bfnrt".indexOf(escaped);
                need(known >= 0);
                out.append("\"\\/\b\f\n\r\t".charAt(known));
            }
        }
        return out.toString();
    }
}
