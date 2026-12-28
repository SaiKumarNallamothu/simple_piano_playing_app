# Flutter applies this file to release builds.
#
# The ads SDK depends on WorkManager 2.7, which creates these classes by name.
# Its own rules keep the classes but not their constructors, and since Android
# Gradle Plugin 9 that is no longer implied. Without the first rule, release
# builds crash at launch; without the second, WorkManager jobs fail.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.InputMerger { <init>(); }
