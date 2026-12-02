# R8 rules for the release build. Flutter, the Firebase plugins and the other
# plugins ship their own consumer rules, so this file only holds extras.

# Flutter's embedding still references the optional Play Core split-install
# classes, which this app does not use.
-dontwarn com.google.android.play.core.**

# Keep stack traces readable enough to locate a crash without exposing names.
-renamesourcefileattribute SourceFile
-keepattributes SourceFile,LineNumberTable
