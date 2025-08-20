# Add project specific ProGuard rules here.
# You can control the set of applied configuration files using the
# proguardFiles setting in build.gradle.
#
# For more details, see
#   http://developer.android.com/guide/developing/tools/proguard.html

# If your project uses WebView with JS, uncomment the following
# and specify the fully qualified class name to the JavaScript interface
# class:
#-keepclassmembers class fqcn.of.javascript.interface.for.webview {
#   public *;
#}

# Uncomment this to preserve the line number information for
# debugging stack traces.
#-keepattributes SourceFile,LineNumberTable

# If you keep the line number information, uncomment this to
# hide the original source file name.
#-renamesourcefileattribute SourceFile

# Kakao SDK ProGuard rules
-keep class com.kakao.sdk.**.model.* { <fields>; }
-keep class * extends com.google.gson.TypeAdapter

# R8 full mode strips generic signatures from return types if not kept.
-if interface * { @retrofit2.http.* public *** *(...); }
-keep,allowoptimization,allowshrinking,allowobfuscation class <3>

# StringConcatFactory 관련 경고 무시
-dontwarn java.lang.invoke.StringConcatFactory

# Firebase 관련 규칙
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# 네이버 지도 SDK ProGuard 규칙 (안드로이드 최적화)
-keep class com.naver.maps.** { *; }
-keep class com.naver.maps.map.** { *; }
-keepclassmembers class com.naver.maps.** { *; }
-dontwarn com.naver.maps.**

# 네이버 지도 관련 네이티브 라이브러리 보호
-keep class com.naver.maps.geometry.** { *; }
-keep class com.naver.maps.map.overlay.** { *; }
-keep class com.naver.maps.map.util.** { *; } 