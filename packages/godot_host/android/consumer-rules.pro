# Every app that uses this module gets these rules in its release (minified) build.
# Godot's native library looks its Java methods up by name, so none of them may be renamed or removed.
-keep class org.godotengine.** { *; }
# Our own activities, and the classes the apps look up by name.
-keep class com.thumbparty.godothost.** { *; }
