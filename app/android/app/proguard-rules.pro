# Release builds shrink code with R8. These classes are made by name at run time, so R8 must keep them.

# WorkManager makes its Room database by reflection (crash on start without this).
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }

# Takzo's background jobs and receivers (SMS, nightly summary, update check, installer).
-keep class com.shabbirashab.takzo.** extends androidx.work.ListenableWorker { <init>(...); }
-keep class com.shabbirashab.takzo.** extends android.content.BroadcastReceiver { <init>(...); }
