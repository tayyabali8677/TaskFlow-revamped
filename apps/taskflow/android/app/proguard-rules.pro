# Extra R8 keep rules for the release build (P9-T11). Flutter's own rules and
# the default optimize rules are added by the Flutter Gradle plugin. Only
# plugins this app really uses are listed; add the rules for audio capture and
# speech (record, sherpa) in the change that adds them.

# flutter_local_notifications: notification details are stored as JSON with
# Gson and read back by reflection when a boot or reschedule receiver fires;
# renamed fields would silently drop every scheduled reminder after a reboot.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepattributes Signature, *Annotation*, InnerClasses, EnclosingMethod
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-dontwarn com.google.gson.**

# audioplayers (focus sound): platform channels are resolved by class name.
-keep class xyz.luan.audioplayers.** { *; }

# Our own MainActivity and any future platform channel classes.
-keep class com.tayyabali.taskflow.** { *; }
