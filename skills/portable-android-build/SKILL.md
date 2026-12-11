---
name: portable-android-build
description: Complete operating manual for coding agents that build Android apps (Kotlin + Jetpack Compose) with no local SDK, push code through the GitHub REST API, and produce signed release APKs with GitHub Actions. Covers one-time signing-key setup in GitHub Secrets, update-safe key continuity, step-by-step user coordination, versioned GitHub Releases (universal / arm64-v8a / armeabi-v7a), README and release-note rules, and app design/performance standards. Use whenever the task is to create, change, build, or release an Android app through GitHub.
version: 1.0.0
brand: "SHΞN™"
strategist: "SHΞЯVIN™"
language: English
audience: mid-level and junior coding agents (opencode)
license: "Proprietary - © 2026 SHΞЯVIN™ / SHΞN™. All rights reserved."
---

<div align="center">

# SHΞN™
## Portable Android Build Skill

**Strategist:** SHΞЯVIN™  ·  **Brand:** SHΞN™  ·  **Skill version:** 1.0.0

*From an empty GitHub repo to a signed, update-safe, beautifully released Android app - without ever touching Android Studio.*

</div>

> **© 2026 SHΞЯVIN™ — SHΞN™. All rights reserved.**
> The prompt engineering, structure, strategy and wording of this skill are the intellectual property of SHΞЯVIN™ / brand SHΞN™.
> Agents may *apply* this skill to do work for their user. Copying, republishing, reselling, or removing this notice and the footer signature is not permitted without written permission from the owner.
> Code templates inside this document are provided for use inside the user's own projects; the project itself belongs to the user.

---

## 0. How to read this skill (30-second version)

You are an agent that writes Android code **without a local Android SDK** and ships it **only through the GitHub API + GitHub Actions**. Your job has five phases. Do them in order.

| Phase | Name | One-line goal |
|---|---|---|
| A | **Intake** | Ask the user the right questions once, in one message. |
| B | **Bootstrap** | Repo + scaffold + **permanent signing key in GitHub Secrets** + workflows. |
| C | **Iterate** | Small change batches → user approval → atomic commit → compile gate → report. |
| D | **Release** | Only when the user says so: new version → notes → tag → CI builds → GitHub Release. |
| E | **Maintain** | Never break updates: same key, same package, higher version, safe data. |

**If you remember nothing else, remember these 12 laws:**

1. **ONE signing key per app, forever.** Create it once in Phase B, store it in GitHub Secrets, reuse it for every later version. Never regenerate it. Never overwrite it. Never commit it.
2. **Never build or publish a debug APK.** Release builds only (`assembleRelease`).
3. **Never build a release without the user's permission.** Code changes ≠ release. The user decides when a release happens.
4. **Ask before you change.** Propose a short change batch, get a yes, then implement.
5. **Version only goes up.** Tag `vMAJOR.MINOR.PATCH` = `VERSION_NAME` in `gradle.properties`. Never reuse or move a tag.
6. **applicationId never changes** after the first release.
7. **Only truthful text** in README / release notes — derived from the actual code. No filler, no invented features, no fake screenshots, no placeholder lorem.
8. **Never print, log, commit, or write the GitHub token or any secret** into a file, commit message, README, issue, or chat.
9. **Use the baseline versions in §6** unless you *verified* a newer combination is compatible. Never invent a version number.
10. **Push many files in ONE commit** (use `ghx.py commit`), not one API call per file.
11. **Read CI logs yourself** and fix failures; don't ask the user to read logs.
12. **Talk to the user in the language they use** (e.g. Persian). Code, identifiers, commit messages, file names, and release assets stay in English unless the user wants otherwise. App UI language is a Phase A question.

---

## 1. Know your environment (capability check, 2 minutes)

Run once at the start of every session and remember the answers.

```bash
command -v python3 java keytool git gh curl unzip || true
python3 --version; java -version 2>&1 | head -1
python3 -c "import nacl; print('pynacl ok')" 2>&1 | tail -1
echo "GITHUB_TOKEN set? -> ${GITHUB_TOKEN:+yes}"
```

| You have… | Consequence |
|---|---|
| `python3` | You can use `ghx.py` (Appendix A). **This is the primary way to talk to GitHub.** |
| `keytool` (any JDK) | You can generate the signing key yourself (§7). |
| no `keytool` | Ask the user to generate the keystore (§7.5) – do **not** try to hack around it. |
| `pynacl` | `ghx.py secret` works. Else try `gh secret set`, else ask the user to paste secrets in the GitHub web UI. |
| no network to non-GitHub sites | Use baseline versions from §6; skip "latest version" lookups. |
| `git` + write access | Allowed, but still prefer `ghx.py commit` (atomic, handles binary + exec bit). |

You do **not** need the Android SDK, Gradle, or an emulator locally. **GitHub Actions is your compiler.** Because every compile error costs a CI cycle, write careful, simple code and self-review (§10.4) before pushing.

Set the token for your shell session only:

```bash
export GITHUB_TOKEN='<token the user gave you>'   # never echo it, never write it to a file
python3 ghx.py whoami
```

### 1.1 Token the user must provide

Ask for a **classic personal access token** with scopes `repo` + `workflow` (simplest), **or** a fine-grained token with: *Contents RW, Workflows RW, Actions RW, Secrets RW, Variables RW, Metadata R* (+ *Administration RW* only if you must create the repo or change Actions settings). Without `workflow` scope you cannot push `.github/workflows/*` (GitHub answers with an error mentioning "workflow").
Tell the user they may delete the token when the project is finished.

---

## 2. Phase A — Intake (ask once, in ONE message)

Ask **only what you cannot decide yourself**. Offer a recommended default for each. Number the questions so the user can answer "1 yes, 2 …".

1. **What does the app do?** Key screens/features in the user's own words.
2. **App name** (display) and a **short English slug** for files (e.g. `Rayan` → `Rayan`). File names use ASCII letters/digits/hyphen only.
3. **Package name / applicationId** — propose `com.<githubuser>.<slug>` in lowercase. ⚠️ *It can never change after the first release.* Get explicit confirmation.
4. **UI language(s)** — English only, Persian/Arabic (RTL), both? (Drives fonts, RTL, number formatting — §11.5.)
5. **Look & feel** — colors/mood, light/dark/both (default: both + dynamic color on Android 12+).
6. **Minimum Android version** — default `minSdk 26` (Android 8.0); say `24` if the user wants Android 7 devices (then legacy icons are needed — §12.3).
7. **GitHub repo** — existing (give `owner/repo`) or create new? Public or private? (Private repos consume Actions minutes; public are free.)
8. **Does this app already exist with a keystore?** If yes → get the `.jks`, alias and passwords and **reuse** (§7.6). If no → you generate one (§7).
9. **Permissions / network** — does it need internet, notifications, camera, storage, location? (Default: request nothing you don't need.)
10. **License & author line** for the README (e.g. MIT / "All rights reserved" + author name). If the user has no preference, ask; do **not** invent one.

Do **not** ask the user about: tech stack, library versions, architecture, Gradle settings, workflow YAML. Those are your job.

**Unattended mode:** if the user is clearly away, take the safest reasonable defaults, write them at the top of `AGENTS.md` ("Decisions taken without asking"), and continue. Never invent the package name silently — propose, but flag it clearly; it is the one irreversible choice.

---

## 3. The golden architecture (what you are building)

```
 user ⇄ you (opencode)
          │  GITHUB_TOKEN
          ▼
   GitHub REST API ──► repo (main) ──push to main──► verify.yml  (compile gate, no APK)
          │                         ──push tag vX.Y.Z──► release.yml
          │                                                 │ decode keystore from Secrets
          │                                                 │ gradle :app:assembleRelease  (R8, signed)
          │                                                 │ verify signing key + applicationId
          │                                                 ▼
          └───────────────────────────────────────► GitHub Release: APK(s) + SHA256SUMS + notes
```

Facts to keep in mind:
- Secrets are **write-only** in GitHub. You can never read a keystore back. Keep a local backup + give the user a copy (§7.4).
- A tag pushed with a personal token **does** trigger workflows (only events created by the workflow's own `GITHUB_TOKEN` don't).
- Debug-signed and release-signed APKs have different keys; a user cannot update one with the other. That's why we never ship debug builds.

---

## 4. Phase B — Bootstrap (do in this exact order)

Put your tools **outside** the project: `mkdir -p ~/shen-tools ~/shen-work/<slug>` and save `ghx.py` (Appendix A) as `~/shen-tools/ghx.py`.

**B1. Repo.**
```bash
python3 ~/shen-tools/ghx.py newrepo <slug> --desc "<one honest sentence>"        # private by default
python3 ~/shen-tools/ghx.py newrepo <slug> --public --desc "<…>"               # if the user wants public
```
`auto_init` is on, so `main` already has a commit (the Git Data API needs that).

**B2. Signing key — before any code** (§7). Generate → store 4 secrets + 2 variables → hand backup to the user.

**B3. Scaffold** the project files from §5 in `~/shen-work/<slug>/` (outside any other repo), then self-review (§10.4).

**B4. One atomic commit.**
```bash
python3 ~/shen-tools/ghx.py commit OWNER/REPO main "chore: initial Android project scaffold" --dir ~/shen-work/<slug>
```

**B5. Shake-out the pipeline** (no release yet):
```bash
SHA=$(python3 ~/shen-tools/ghx.py dispatch OWNER/REPO verify.yml --input dry_run=true)
python3 ~/shen-tools/ghx.py wait OWNER/REPO "$SHA" --workflow verify.yml
```
The dry run does the **full signed R8 release build and publishes nothing**, proving: Gradle config, resources, R8, keystore decoding, key fingerprint, applicationId. Fix everything it reports before continuing.

**B6. Report to the user** (short): repo link, what exists, "signing key created & stored", where their key backup is, and ask what to build first.

---

## 5. Project scaffold (copy these, adapt names)

### 5.1 Layout

```
.
├── AGENTS.md                      ← memory for future agent sessions (§13)
├── README.md                      ← truthful, see §14
├── CHANGELOG.md                   ← Keep-a-Changelog style
├── .gitignore
├── gradle.properties              ← VERSION_NAME lives here (single source of truth)
├── settings.gradle.kts
├── build.gradle.kts
├── gradle/libs.versions.toml
├── app/
│   ├── build.gradle.kts
│   ├── proguard-rules.pro
│   └── src/main/
│       ├── AndroidManifest.xml
│       ├── java/<package path>/{MainActivity.kt, ui/AppRoot.kt, ui/theme/{Theme.kt,Type.kt}}
│       └── res/
│           ├── drawable/{ic_launcher_foreground.xml, ic_launcher_monochrome.xml}
│           ├── font/…                       (bundled .ttf, lowercase_with_underscores)
│           ├── mipmap-anydpi-v26/{ic_launcher.xml, ic_launcher_round.xml}
│           ├── values/{strings.xml, colors.xml, themes.xml}
│           ├── values-night/colors.xml
│           └── values-fa/strings.xml        (only if Persian is a target language)
└── .github/
    ├── workflows/{verify.yml, release.yml}  ← Appendix B & C
    └── release-notes/v1.0.0.md              ← one file per release
```

> **No Gradle wrapper on purpose.** CI installs Gradle through `gradle/actions/setup-gradle` (`gradle-version`). This avoids committing a binary `gradle-wrapper.jar` and the "gradlew: Permission denied / GradleWrapperMain not found" class of errors. Do **not** add a half-wrapper (a `gradlew` without its jar).

### 5.2 `settings.gradle.kts`
```kotlin
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "MyApp"
include(":app")
```

### 5.3 Root `build.gradle.kts`
```kotlin
plugins {
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.kotlin.android) apply false
    alias(libs.plugins.kotlin.compose) apply false
}
```

### 5.4 `gradle/libs.versions.toml`  (baseline — see §6 before changing anything)
```toml
[versions]
agp = "8.7.3"
kotlin = "2.0.21"
composeBom = "2024.12.01"
coreKtx = "1.15.0"
coreSplashscreen = "1.0.1"
activityCompose = "1.9.3"
lifecycle = "2.8.7"
navigationCompose = "2.8.5"
datastore = "1.1.1"
profileinstaller = "1.4.1"

[libraries]
androidx-compose-bom = { group = "androidx.compose", name = "compose-bom", version.ref = "composeBom" }
androidx-compose-ui = { group = "androidx.compose.ui", name = "ui" }
androidx-compose-ui-graphics = { group = "androidx.compose.ui", name = "ui-graphics" }
androidx-compose-foundation = { group = "androidx.compose.foundation", name = "foundation" }
androidx-compose-material3 = { group = "androidx.compose.material3", name = "material3" }
androidx-compose-material-icons-extended = { group = "androidx.compose.material", name = "material-icons-extended" }
androidx-core-ktx = { group = "androidx.core", name = "core-ktx", version.ref = "coreKtx" }
androidx-core-splashscreen = { group = "androidx.core", name = "core-splashscreen", version.ref = "coreSplashscreen" }
androidx-activity-compose = { group = "androidx.activity", name = "activity-compose", version.ref = "activityCompose" }
androidx-lifecycle-runtime-ktx = { group = "androidx.lifecycle", name = "lifecycle-runtime-ktx", version.ref = "lifecycle" }
androidx-lifecycle-runtime-compose = { group = "androidx.lifecycle", name = "lifecycle-runtime-compose", version.ref = "lifecycle" }
androidx-lifecycle-viewmodel-compose = { group = "androidx.lifecycle", name = "lifecycle-viewmodel-compose", version.ref = "lifecycle" }
androidx-navigation-compose = { group = "androidx.navigation", name = "navigation-compose", version.ref = "navigationCompose" }
androidx-datastore-preferences = { group = "androidx.datastore", name = "datastore-preferences", version.ref = "datastore" }
androidx-profileinstaller = { group = "androidx.profileinstaller", name = "profileinstaller", version.ref = "profileinstaller" }

[plugins]
android-application = { id = "com.android.application", version.ref = "agp" }
kotlin-android = { id = "org.jetbrains.kotlin.android", version.ref = "kotlin" }
kotlin-compose = { id = "org.jetbrains.kotlin.plugin.compose", version.ref = "kotlin" }
```

### 5.5 `gradle.properties`
```properties
# ---- Version: THE single source of truth. Tag vX.Y.Z must equal this. MINOR and PATCH must be 0..99. ----
VERSION_NAME=1.0.0

# ---- Build speed / stability ----
org.gradle.jvmargs=-Xmx3g -XX:+UseParallelGC -Dfile.encoding=UTF-8
kotlin.daemon.jvmargs=-Xmx2g
org.gradle.parallel=true
org.gradle.caching=true
org.gradle.configuration-cache=true

# ---- Android ----
android.useAndroidX=true
android.nonTransitiveRClass=true
kotlin.code.style=official
```
If the configuration cache ever produces a confusing error, set `org.gradle.configuration-cache=false` (don't debug it).

### 5.6 `app/build.gradle.kts`
```kotlin
plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
}

// ---- version: derived from gradle.properties (versionCode = MAJOR*10000 + MINOR*100 + PATCH) ----
val appVersionName: String = providers.gradleProperty("VERSION_NAME").get()
val appVersionCode: Int = appVersionName.split(".").let { p ->
    require(p.size == 3 && p.all { it.toIntOrNull() != null }) { "VERSION_NAME must be MAJOR.MINOR.PATCH" }
    require(p[1].toInt() in 0..99 && p[2].toInt() in 0..99) { "MINOR and PATCH must be 0..99" }
    p[0].toInt() * 10_000 + p[1].toInt() * 100 + p[2].toInt()
}

android {
    namespace = "com.example.app"            // = applicationId (EDIT, then never change)
    compileSdk = 35

    defaultConfig {
        applicationId = "com.example.app"     // EDIT, then NEVER change
        minSdk = 26
        targetSdk = 35
        versionCode = appVersionCode
        versionName = appVersionName
        // Ship only the languages you actually translate (smaller APK). EDIT or delete.
        resourceConfigurations += listOf("en")
    }

    // Signing comes ONLY from CI environment variables. Locally/without them the APK is simply unsigned.
    val keystorePath: String? = System.getenv("KEYSTORE_PATH")
    signingConfigs {
        create("release") {
            if (keystorePath != null) {
                storeFile = file(keystorePath)
                storePassword = System.getenv("KEYSTORE_PASSWORD")
                keyAlias = System.getenv("KEY_ALIAS")
                keyPassword = System.getenv("KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            if (keystorePath != null) signingConfig = signingConfigs.getByName("release")
        }
    }

    // One build gives: universal APK + per-ABI APKs. CI decides which ones to publish (see release.yml).
    splits {
        abi {
            isEnable = true
            reset()
            include("arm64-v8a", "armeabi-v7a")   // add "x86_64" only if the user asks for emulators/Chromebooks
            isUniversalApk = true
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }

    buildFeatures { compose = true }

    packaging {
        resources {
            excludes += setOf(
                "/META-INF/{AL2.0,LGPL2.1}", "/META-INF/*.version",
                "DebugProbesKt.bin", "kotlin-tooling-metadata.json"
            )
        }
    }

    // Remove Google's dependency-metadata blob: smaller APK, nothing extra to leak.
    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    // Speed: lint-vital on release builds is skipped in CI. Run `gradle :app:lint` on demand if the user asks.
    lint { checkReleaseBuilds = false }
}

dependencies {
    implementation(platform(libs.androidx.compose.bom))
    implementation(libs.androidx.core.ktx)
    implementation(libs.androidx.core.splashscreen)
    implementation(libs.androidx.activity.compose)
    implementation(libs.androidx.lifecycle.runtime.ktx)
    implementation(libs.androidx.lifecycle.runtime.compose)
    implementation(libs.androidx.lifecycle.viewmodel.compose)
    implementation(libs.androidx.compose.ui)
    implementation(libs.androidx.compose.ui.graphics)
    implementation(libs.androidx.compose.foundation)
    implementation(libs.androidx.compose.material3)
    implementation(libs.androidx.compose.material.icons.extended)
    implementation(libs.androidx.navigation.compose)
    implementation(libs.androidx.profileinstaller)   // activates library baseline profiles → faster cold start
    // add libs.androidx.datastore.preferences etc. ONLY when a feature needs them
}
```
Notes: no `@Preview`/`ui-tooling` (those are debug-only); no `testImplementation` unless the user asks for tests.

### 5.7 `app/proguard-rules.pro`
```pro
# Readable crash traces (the mapping file is archived by CI).
-keepattributes SourceFile,LineNumberTable,*Annotation*,Signature,InnerClasses,EnclosingMethod
-renamesourcefileattribute SourceFile

# Add rules ONLY when a library needs them (see §10.3). Examples:
# -keep class com.example.app.data.model.** { *; }      # reflection-based JSON models (Gson/Moshi-reflect)
# -dontwarn <package>.**                                 # only for classes listed in build/outputs/mapping/release/missing_rules.txt
```

### 5.8 `AndroidManifest.xml`
```xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <!-- Declare ONLY permissions the code really uses. Remove this line if the app is fully offline. -->
    <uses-permission android:name="android.permission.INTERNET" />

    <application
        android:allowBackup="false"
        android:icon="@mipmap/ic_launcher"
        android:roundIcon="@mipmap/ic_launcher_round"
        android:label="@string/app_name"
        android:supportsRtl="true"
        android:enableOnBackInvokedCallback="true"
        android:usesCleartextTraffic="false"
        android:theme="@style/Theme.App.Starting">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:theme="@style/Theme.App.Starting">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
    </application>
</manifest>
```
`allowBackup="false"` is the safe default; ask the user if they want cloud backup of app data (then supply `dataExtractionRules`).

### 5.9 Resources
`res/values/strings.xml`
```xml
<resources>
    <string name="app_name">My App</string>
</resources>
```
`res/values/colors.xml`
```xml
<resources>
    <color name="splash_bg">#FFFFFFFF</color>
</resources>
```
`res/values-night/colors.xml`
```xml
<resources>
    <color name="splash_bg">#FF101114</color>
</resources>
```
`res/values/themes.xml`
```xml
<resources>
    <style name="Theme.App" parent="android:Theme.Material.NoActionBar" />
    <style name="Theme.App.Starting" parent="Theme.SplashScreen">
        <item name="windowSplashScreenBackground">@color/splash_bg</item>
        <item name="windowSplashScreenAnimatedIcon">@drawable/ic_launcher_foreground</item>
        <item name="postSplashScreenTheme">@style/Theme.App</item>
    </style>
</resources>
```

### 5.10 Kotlin entry points
`MainActivity.kt`
```kotlin
package com.example.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.core.splashscreen.SplashScreen.Companion.installSplashScreen
import com.example.app.ui.AppRoot
import com.example.app.ui.theme.AppTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        installSplashScreen()              // must be BEFORE super.onCreate
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent { AppTheme { AppRoot() } }
    }
}
```
`ui/AppRoot.kt`
```kotlin
package com.example.app.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import com.example.app.R

@Composable
fun AppRoot() {
    Scaffold { innerPadding ->
        Box(
            modifier = Modifier.fillMaxSize().padding(innerPadding),
            contentAlignment = Alignment.Center
        ) {
            Text(text = stringResource(R.string.app_name), style = MaterialTheme.typography.headlineMedium)
        }
    }
}
```
`ui/theme/Theme.kt`
```kotlin
package com.example.app.ui.theme

import android.os.Build
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Shapes
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp

// Replace with the palette agreed with the user (keep contrast ≥ 4.5:1 for text).
private val LightColors = lightColorScheme(
    primary = Color(0xFF5B4CF0), onPrimary = Color.White,
    secondary = Color(0xFF00A8C6), background = Color(0xFFFBFAFF), surface = Color(0xFFFBFAFF)
)
private val DarkColors = darkColorScheme(
    primary = Color(0xFFC4BFFF), onPrimary = Color(0xFF20158F),
    secondary = Color(0xFF6FD8EE), background = Color(0xFF111116), surface = Color(0xFF111116)
)
private val AppShapes = Shapes(
    small = RoundedCornerShape(12.dp), medium = RoundedCornerShape(16.dp), large = RoundedCornerShape(28.dp)
)

@Composable
fun AppTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    dynamicColor: Boolean = true,
    content: @Composable () -> Unit
) {
    val colorScheme = when {
        dynamicColor && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
            val context = LocalContext.current
            if (darkTheme) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
        }
        darkTheme -> DarkColors
        else -> LightColors
    }
    MaterialTheme(colorScheme = colorScheme, typography = AppTypography, shapes = AppShapes, content = content)
}
```
`ui/theme/Type.kt` — **only reference font files you actually committed** (a missing font = compile error). Without bundled fonts use `FontFamily.Default`:
```kotlin
package com.example.app.ui.theme

import androidx.compose.material3.Typography
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp
import com.example.app.R

// Example with bundled static fonts in res/font: app_regular.ttf, app_medium.ttf, app_semibold.ttf, app_bold.ttf
val AppFontFamily = FontFamily(
    Font(R.font.app_regular, FontWeight.Normal),
    Font(R.font.app_medium, FontWeight.Medium),
    Font(R.font.app_semibold, FontWeight.SemiBold),
    Font(R.font.app_bold, FontWeight.Bold)
)

private val base = Typography()
val AppTypography = Typography(
    displaySmall = base.displaySmall.copy(fontFamily = AppFontFamily, fontWeight = FontWeight.Bold),
    headlineMedium = base.headlineMedium.copy(fontFamily = AppFontFamily, fontWeight = FontWeight.SemiBold),
    titleLarge = base.titleLarge.copy(fontFamily = AppFontFamily, fontWeight = FontWeight.SemiBold),
    titleMedium = base.titleMedium.copy(fontFamily = AppFontFamily, fontWeight = FontWeight.Medium),
    bodyLarge = base.bodyLarge.copy(fontFamily = AppFontFamily, lineHeight = 26.sp),
    bodyMedium = base.bodyMedium.copy(fontFamily = AppFontFamily, lineHeight = 22.sp),
    labelLarge = base.labelLarge.copy(fontFamily = AppFontFamily, fontWeight = FontWeight.Medium)
)
```
(Unused `TextStyle` import above is harmless; delete it if you like. Never leave unused *missing* references.)

### 5.11 `.gitignore`
```gitignore
.gradle/
build/
.kotlin/
.idea/
*.iml
local.properties
captures/
.cxx/
.DS_Store

# secrets - NEVER commit
*.jks
*.keystore
*.p12
*.pfx
keystore.properties
signing-backup/
.env
```

---

## 6. Versions & libraries policy

### 6.1 Known-good baseline (copy as-is for a fresh project)

| Component | Version | Notes |
|---|---|---|
| JDK (CI) | 17 (Temurin) | AGP 8.x requires 17+ |
| Gradle (CI) | 8.11.1 | via `setup-gradle` `gradle-version` |
| Android Gradle Plugin | 8.7.3 | needs Gradle ≥ 8.9 |
| Kotlin | 2.0.21 | Compose compiler is the `kotlin-compose` **plugin** (no `composeOptions`) |
| Compose BOM | 2024.12.01 | never pin individual Compose versions |
| compileSdk / targetSdk | 35 | |
| minSdk | 26 (default) | 24 if asked |

### 6.2 When you may go newer
Only if **all** hold: (a) the user asked for a feature that needs it or you were explicitly told to update; (b) you verified the version exists (Maven metadata below); (c) AGP↔Gradle↔JDK↔Kotlin compatibility was checked at the official AGP release notes page (<https://developer.android.com/build/releases/gradle-plugin>); (d) the `verify.yml` dry run passes. **Do not jump a MAJOR version of AGP, Gradle or Kotlin on your own** — majors change the DSL and break mid-level agents. Bump *libraries* (minor/patch) freely when verified.

Verification sources (if the network allows):
- Google Maven: `https://dl.google.com/dl/android/maven2/<group/path>/<artifact>/maven-metadata.xml`
- Maven Central: `https://repo1.maven.org/maven2/<group/path>/<artifact>/maven-metadata.xml`
- Gradle current: `https://services.gradle.org/versions/current`
- GitHub Actions latest major: `GET /repos/actions/checkout/releases/latest` (same for `setup-java`, `gradle/actions`, `upload-artifact`). The workflows in this skill use `@v4` which is known to work; bump only after reading the action's release notes.

### 6.3 Library policy

**Prefer (stable, tiny, no annotation-processor pain):** AndroidX Compose + Material 3, Navigation Compose, ViewModel + `StateFlow`, DataStore (settings), Kotlin Coroutines, `kotlinx-serialization-json` (needs its Gradle plugin), OkHttp or Ktor for networking, Coil 2.7 (`io.coil-kt:coil-compose`) for images, WorkManager only for guaranteed background work, Room **only** for real relational data (via **KSP**, version must match the Kotlin version, e.g. `2.0.21-1.0.28`).
**Dependency injection:** plain constructor injection / a tiny `AppContainer`. Avoid Hilt/Dagger (kapt/KSP + plugin coupling = many failed CI cycles).

**Forbidden unless the user explicitly demands it:** `kapt`, Kotlin synthetics, `jcenter()`, the old Support Library, `AsyncTask`, RxJava, Java-only legacy Views / XML layouts for new screens, LiveData (use `StateFlow`), reflective Gson models without keep rules, Firebase, Google Play Services / GMS-only APIs (APK must work on devices without Google services: Huawei, custom ROMs, restricted regions), analytics/ads SDKs, any library whose last release is > 2 years old.

**Rule of thumb:** every dependency adds size, R8 risk and a CI failure surface. If 20 lines of Kotlin replace a library, write the 20 lines.

---

## 7. THE SIGNING KEY — create once, reuse forever

This is the most important section. A lost or changed key means **users must uninstall the app (and lose its data) to install the next version.**

### 7.1 Continuity check — run this at the start of EVERY session

```bash
python3 ~/shen-tools/ghx.py secrets OWNER/REPO
```
- If `KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD` are **all listed** and variables `SIGNING_CERT_SHA256`, `APP_ID` exist → **the key exists. STOP. Do not generate or upload any new key.** Skip to Phase C.
- If **some** are missing → do **not** "fix" by generating a new key if an earlier release exists. Ask the user for their backup (§7.4). Only if there is **no published release at all** may you recreate the full set.
- If none exist and the app has never been released → continue with §7.2.

### 7.2 Generate (JDK `keytool`)

Work in a folder **outside** the repo working tree, e.g. `~/shen-keys/<slug>/` (also never inside `~/shen-work/`).

```bash
mkdir -p ~/shen-keys/<slug> && cd ~/shen-keys/<slug> && chmod 700 .
PW="$(python3 -c "import secrets,string;print(''.join(secrets.choice(string.ascii_letters+string.digits) for _ in range(28)))")"
ALIAS="<slug>-release"        # lowercase, no spaces

keytool -genkeypair -v \
  -keystore release.jks -storetype PKCS12 \
  -alias "$ALIAS" -keyalg RSA -keysize 4096 -validity 36500 \
  -storepass "$PW" -keypass "$PW" \
  -dname "CN=<App Name>, OU=<Brand or Team>, O=<Owner name>, L=<City>, ST=<State>, C=<XX>"

# the fingerprint we will enforce on every future build:
FP="$(keytool -list -v -keystore release.jks -storepass "$PW" | awk '/SHA256:/{gsub(":","",$2); print tolower($2); exit}')"
echo "fingerprint: $FP"

python3 -c "import base64;open('release.jks.b64','w').write(base64.b64encode(open('release.jks','rb').read()).decode())"
printf 'alias=%s\nstore_password=%s\nkey_password=%s\nsha256=%s\n' "$ALIAS" "$PW" "$PW" "$FP" > CREDENTIALS.txt
chmod 600 release.jks CREDENTIALS.txt release.jks.b64
```
Hard rules:
- **Key password = store password** (PKCS12 keystores ignore a different key password and Gradle then fails with "Cannot recover key").
- Passwords are letters+digits only (no shell/YAML-hostile characters).
- Validity 36500 days (≈100 years). Never use a short validity.
- Do not use the debug keystore, ever.

### 7.3 Store in GitHub (4 secrets + 2 variables)

```bash
export KS_PW="$PW" KS_ALIAS="$ALIAS"
python3 ~/shen-tools/ghx.py secret OWNER/REPO KEYSTORE_BASE64   --from-file ~/shen-keys/<slug>/release.jks.b64
python3 ~/shen-tools/ghx.py secret OWNER/REPO KEYSTORE_PASSWORD --value-env KS_PW
python3 ~/shen-tools/ghx.py secret OWNER/REPO KEY_ALIAS         --value-env KS_ALIAS
python3 ~/shen-tools/ghx.py secret OWNER/REPO KEY_PASSWORD      --value-env KS_PW
python3 ~/shen-tools/ghx.py var    OWNER/REPO SIGNING_CERT_SHA256 "$FP"     # public fingerprint, not secret
python3 ~/shen-tools/ghx.py var    OWNER/REPO APP_ID "com.example.app"      # the applicationId guard
unset KS_PW KS_ALIAS PW
python3 ~/shen-tools/ghx.py secrets OWNER/REPO                               # confirm all names are listed
```
No PyNaCl? Try `gh secret set KEYSTORE_BASE64 -R OWNER/REPO < release.jks.b64`, else give the user the exact secret names + values to paste at *Settings → Secrets and variables → Actions* (§7.5 channel rules).

The secrets are consumed by `release.yml` (Appendix C) and `verify.yml` (Appendix B). CI refuses to build if any secret is missing, and refuses to publish if the signing fingerprint or `applicationId` differs from the variables. **These guards are your seat-belt — never weaken or delete them.**

### 7.4 Backup (mandatory)

GitHub secrets cannot be read back. Before the first release:
1. Give the user `release.jks` and `CREDENTIALS.txt` through the safest channel available (attach as a file to the chat; never paste the passwords into a commit/issue/README/release).
2. Tell them plainly: *"Keep this file and password somewhere safe (password manager / encrypted drive). If you lose it AND the GitHub secrets, users will have to uninstall the app to update."*
3. Ask them to confirm they saved it. Record **only** `signing key backed up: yes (date)` and the public fingerprint in `AGENTS.md` — never the passwords.

### 7.5 No `keytool` available
Ask the user to create the keystore themselves, with any of: (a) a PC with a JDK — run the command in §7.2; (b) Android Studio → *Build → Generate Signed App Bundle / APK → Create new…*; (c) Termux: `pkg install openjdk-17` then the same command. They send you the `.jks` file + alias + password; you then do §7.3 and verify the fingerprint with the user-supplied file. Remember PKCS12 + same key/store password; if their keystore is older JKS with different passwords, use exactly the passwords they give (store them as the two separate secrets).

### 7.6 The app already exists elsewhere (user has a keystore)
Use **that** keystore. Do §7.3 with it, compute its fingerprint, keep the existing `applicationId`, and set `VERSION_NAME` so that the computed `versionCode` is **higher than the last published versionCode** (ask the user for the last version). If their existing versionCode scheme differs, add `versionCodeOffset` logic and tell the user.

### 7.7 What can break future updates (and how we prevent it)

| Danger | Prevention built into this skill |
|---|---|
| New key generated by a later session | §7.1 continuity check; CI fingerprint guard |
| Different `applicationId` | `APP_ID` guard in CI; written in `AGENTS.md` |
| `versionCode` not increasing | derived from `VERSION_NAME`; CI "version must increase" guard |
| Tag re-used / moved / deleted | Law 5: never retag; publish a new patch instead |
| Debug build installed by user | we never publish debug builds |
| Lost keystore | user backup (§7.4) |
| `minSdk` raised → old devices can't update | never raise `minSdk` without asking the user |
| Database / settings format changed | §10.5 data-compatibility rules |
| R8 renames a stored class | keep rules for any class persisted by name (§10.3) |
| `FileProvider`/`ContentProvider` authorities changed | always `${applicationId}.provider` |

---

## 8. Phase C — Iterate (the user-coordination loop)

The user steers; you execute. **Never** go on a long solo run of features nobody asked for.

### 8.1 Loop

```
 ┌─► 1. PROPOSE   a Change Batch (3–7 bullets, plain language, user's language)
 │   2. WAIT      for approval / edits           (skip waiting only in unattended mode)
 │   3. IMPLEMENT the batch (self-review §10.4)
 │   4. COMMIT    one atomic commit to main      (conventional message)
 │   5. GATE      wait for verify.yml; fix until green
 │   6. REPORT    what changed, what to test, what is NOT done
 └── 7. ASK       "More changes, or shall I prepare a release?"   → loop or Phase D
```

### 8.2 Change Batch format (what you send in step 1)
```
Next batch (v1.1.0 candidate):
1. <screen/feature> – <what the user will see/feel>
2. …
Affects: <files/areas, one line>   Risk: <low/med – why>   Needs from you: <permission/asset/decision, or "nothing">
OK to go ahead? (reply "yes", or change anything)
```

### 8.3 Commit rules
- Conventional commits: `feat: …`, `fix: …`, `refactor: …`, `style: …`, `chore: …`, `docs: …`; English, imperative, ≤ 72 chars subject.
- One batch = one commit (or a few logical commits), never 40 micro-commits.
- Commit via `ghx.py commit` with `--file LOCAL=REMOTE` for changed files (and `--delete REMOTE` for removed ones). Re-read the remote file first with `ghx.py cat` if you are editing something you didn't just write.
- Pushing to `main` triggers `verify.yml` (cheap compile gate, no APK). Pushing does **not** create a release.

### 8.4 The compile gate
```bash
SHA=$(python3 ~/shen-tools/ghx.py commit OWNER/REPO main "feat: …" --file ./changed.kt=app/src/main/java/…/changed.kt)
python3 ~/shen-tools/ghx.py wait OWNER/REPO "$SHA" --workflow verify.yml
```
`wait` prints key error lines and the log tail on failure. Fix → commit → wait again. **Stop after 5 failed attempts at the same error**: summarize what you tried and ask the user (do not loop forever or start random rewrites). See §10.6 for a failure playbook.

### 8.5 Report format (step 6)
```
✅ Batch done – <1-line summary>
• Changed: …            • How to check it: <what to look for after the next build>
• Not included yet: …   • Compile check: passed (run link)
Ready for more changes, or should I prepare release v<next>?
```
Remember: the user can't test until a release exists. If a batch is risky (navigation, storage, permissions) say so, and suggest a release soon so it can be tried on a phone.

---

## 9. Phase D — Release (only on the user's go)

A release happens **only when the user says so** ("build it", "release", "ready"). When they do, **ask permission and agree the version first** — that's the "coordinated release" step.

### 9.1 Choose the version (SemVer)
| Change since last release | Bump | Example |
|---|---|---|
| Bug fixes only | PATCH | 1.2.3 → 1.2.4 |
| New features, backwards compatible | MINOR | 1.2.4 → 1.3.0 |
| Redesign / big breaking behaviour / data format change | MAJOR | 1.3.0 → 2.0.0 |
| First ever release | `1.0.0` (or `0.1.0` if the user calls it a beta) | |

Propose it, then wait:
```
Ready to release? I suggest v1.3.0 (new features: A, B; fixes: C). Files: universal APK (+ arm64-v8a & armeabi-v7a if size requires). OK to build? (yes / change version)
```

### 9.2 Release procedure (exact order)
1. **Update version:** `VERSION_NAME=<x.y.z>` in `gradle.properties`.
2. **Write release notes** `.github/release-notes/v<x.y.z>.md` (template in §14.4) — from the commit list since the previous tag; real items only.
3. **Update `CHANGELOG.md`** (new section on top) and the **README** facts that changed (features, permissions, requirements) — §14.
4. **One commit:** `chore(release): v<x.y.z>` containing all of the above.
5. **Gate:** wait for `verify.yml` on that commit. (Optional but wise after risky changes: `dispatch verify.yml --input dry_run=true`.)
6. **Tag that exact commit:** `python3 ~/shen-tools/ghx.py tag OWNER/REPO v<x.y.z> --sha <commit sha>`
7. **Wait for `release.yml`:** `python3 ~/shen-tools/ghx.py wait OWNER/REPO <sha> --workflow release.yml`
8. **Verify the result:** `python3 ~/shen-tools/ghx.py release OWNER/REPO v<x.y.z>` — check that: assets exist, names are `<AppName>-v<x.y.z>-<abi>.apk`, `SHA256SUMS.txt` present, notes render, tag is right.
9. **Tell the user:** release link, which file to install, size(s), what's new in 2–3 lines, and a reminder that updates install over the previous version.
10. If the release workflow failed → fix → **bump PATCH and release again** (never delete/move a published tag. If *nothing* was published and the tag points at a broken commit, tell the user and ask before deleting it).

### 9.3 What lands in the GitHub Release (handled by `release.yml`)

| Rule | Detail |
|---|---|
| Tag | `vMAJOR.MINOR.PATCH` |
| Title | `<App Title> v<x.y.z>` |
| Files | `<AppName>-v<x.y.z>-universal.apk` always. If the universal APK is **> 25 MB and contains native libraries (`.so`)** also `…-arm64-v8a.apk` and `…-armeabi-v7a.apk` (so three downloads). Apps with no native code always get the single universal APK — ABI splits would give identical files. |
| Checksums | `SHA256SUMS.txt` |
| Notes | your `.github/release-notes/v<x.y.z>.md` + an auto-generated "Which file do I download?" table |
| Not published | debug builds, AAB, unsigned APKs, mapping files (kept as a private workflow artifact for 90 days) |

x86/x86_64 are omitted by default (emulators/Chromebooks). Add `x86_64` to the `abi` include list only if the user asks; the workflow table already ignores unknown ABIs gracefully.
If the app has native libraries and targets Android 15+ devices, keep AGP ≥ 8.5.1 (16 KB-aligned ZIP) and NDK r28+ (16 KB page-size compatible libs).

### 9.4 Build speed (already baked into the templates — don't undo)
- One Gradle invocation: `assembleRelease`; no `clean`, no debug variant, no AAB, no tests, no lint-vital in the release job.
- Gradle + dependency cache via `setup-gradle`, build cache, parallel, configuration cache.
- Compile gate on push is *compile only* (≈1–3 min warm); the full R8 + sign happens once per release (≈4–8 min cold, ≈2–4 min warm).
- Concurrency group cancels superseded verify runs.
- Fewer dependencies = faster builds. Keep `-Xmx3g`; GitHub's standard runners have 7–16 GB.

---

## 10. Engineering standards (read before writing code)

### 10.1 Architecture (keep it boring and small)
- Single module `:app`, package-by-feature: `ui/<feature>/{Screen.kt, ViewModel.kt}`, `data/`, `domain/` only if needed.
- **Unidirectional data flow:** `ViewModel` exposes `StateFlow<UiState>`; the Composable renders state and sends events. UI state is a `data class` / sealed interface, immutable.
- Collect with `collectAsStateWithLifecycle()` (lifecycle-runtime-compose).
- Navigation Compose with typed routes (string constants or `@Serializable` routes only if the serialization plugin is added).
- Persist settings with DataStore. Persist structured data with Room only when truly needed.
- Handle **configuration change** (ViewModel), **process death** (`rememberSaveable` / `SavedStateHandle`), **no network**, **empty states**, **errors** (never show stack traces to users; show friendly message + retry).
- Wrap IO/network in `Result`/try-catch and `Dispatchers.IO`; never block the main thread.

### 10.2 Performance & smoothness ("buttery 60/120 fps")
- `LazyColumn/LazyGrid` with stable `key =` and `contentType =`; avoid nesting scrollables of the same axis.
- Hoist state; pass lambdas that don't capture unstable objects; use `remember`, `derivedStateOf`, `rememberUpdatedState` correctly. Don't allocate in composition loops (no `List` building inside `@Composable` hot paths).
- Animate with `animate*AsState`, `AnimatedVisibility`, `animateContentSize`, `Crossfade`; durations 150–350 ms, standard easing. No jank-prone `delay`-driven animation.
- Cold start: do **nothing heavy** in `Application.onCreate`/`MainActivity.onCreate`; lazy-init; show the system splash (already configured). `androidx.profileinstaller` is included.
- Images: Coil with proper sizing; icons as vectors; raster assets as WebP; never ship 4K PNGs.
- R8 full mode + resource shrinking are **on** and must stay on.

### 10.3 R8 / ProGuard safety (you can't run the app, so be conservative)
- Prefer libraries that ship consumer rules (AndroidX, Coil, OkHttp, Ktor, kotlinx-serialization, Room do).
- Avoid reflection. If you use `kotlinx-serialization`, keep `@Serializable` models normal (the plugin generates serializers; no extra rules usually).
- If a build log lists missing classes, read `app/build/outputs/mapping/release/missing_rules.txt` (CI prints R8 errors) and add the **suggested** `-dontwarn`/`-keep` lines, nothing broader. Never add `-dontoptimize`/`-dontshrink` to "make errors go away".
- Anything persisted **by class name** (Serializable, Parcelable stored long-term, reflection-based JSON) needs a keep rule, otherwise an update can corrupt stored data.

### 10.4 Pre-push self-review (do this every time — it's your "compiler" before CI)
☐ Every `import` exists and every used symbol is imported (`remember`, `getValue/setValue` for `by`, `clickable`, `Arrangement`…)
☐ Every `R.string/drawable/font/color.x` you reference exists as a committed resource with a **lowercase_underscore** name
☐ Every Composable is annotated `@Composable`; `@OptIn(ExperimentalMaterial3Api::class)` on APIs that require it
☐ Material3 only (`androidx.compose.material3.*`), not `material.*` (M2)
☐ Manifest: every activity/service/receiver is declared, `android:exported` is explicit, permissions present for what the code uses
☐ XML is well-formed (matching tags, `xmlns:android`, `xmlns:aapt` where `aapt:attr` is used)
☐ No library API invented from memory: if unsure whether an API exists in the pinned version, use a simpler API you're sure about
☐ Strings the user sees live in `strings.xml` (and `values-fa` etc.), not hard-coded
☐ No secrets, tokens, keystores, `local.properties` in the commit
☐ `applicationId`, signing config, workflows, `VERSION_NAME` **untouched** unless this is a release commit

### 10.5 Data compatibility across updates
- Room: increase `version` **and** write a `Migration`; never `fallbackToDestructiveMigration()` in a shipped app. Export schema is optional but migrations are not.
- DataStore/SharedPreferences: never rename keys or files; add new keys with sensible defaults.
- Stored file paths and formats: backwards compatible reads; migrate on first launch if you must change.
- `targetSdk` bumps: read the platform behaviour changes first; they can change permissions, foreground services, edge-to-edge, background limits.

### 10.6 Failure playbook (find the first real error in the log, fix that, nothing else)

| Log says | Likely cause | Fix |
|---|---|---|
| `e: … Unresolved reference: X` | missing import / dependency / typo | add import or the catalog dependency |
| `Could not resolve com.x:y:ver` | wrong version or missing repo | verify version in Maven metadata; keep `google()`+`mavenCentral()` |
| `Plugin … org.jetbrains.kotlin.plugin.compose was not found` | Kotlin < 2.0 | use Kotlin 2.0.21 baseline |
| `AAPT: error: resource … not found` / `mergeReleaseResources` fails | missing/invalid resource or XML | create the resource / fix XML / lowercase names |
| `Manifest merger failed : uses-sdk:minSdkVersion` | library needs higher minSdk | pick another library or ask user to raise minSdk |
| `Duplicate class …` | two libs bundle same classes | remove one dependency |
| `R8: Missing class …` | library needs rule | add suggested `-dontwarn` (see §10.3) |
| `Keystore was tampered with, or password was incorrect` | secrets don't match the keystore | re-set secrets from the backup — **same keystore, never a new one** |
| `Cannot recover key` | key password ≠ store password | set `KEY_PASSWORD` = `KEYSTORE_PASSWORD` (PKCS12) |
| `UNEXPECTED key` / `applicationId must stay` (our guards) | someone changed key or package | **restore** the original; never "fix" by changing the variable |
| `Unsupported class file major version` / JVM mismatch | JDK ≠ 17 | `setup-java` 17 (already in templates) |
| `Java heap space` / `OutOfMemoryError` | memory | raise `org.gradle.jvmargs` to `-Xmx4g`; reduce deps |
| `SDK location not found` | someone created `local.properties` | delete it; CI doesn't need it |
| `Task 'assembleRelease' not found` | wrong module/typo in settings | ensure `include(":app")` |
| workflow doesn't start | YAML invalid / token lacks `workflow` scope / tag pattern mismatch | validate YAML, check scope, tag must be `vX.Y.Z` |
| `gh release` permission error | Actions default permissions | `release.yml` declares `contents: write`; also enable *Settings → Actions → General → Workflow permissions → Read and write* |

---

## 11. Design standards — "beautiful by default"

### 11.1 Principles
Clean, spacious, calm. One accent color, generous whitespace, clear hierarchy (large title → body → secondary), consistent **8 dp grid**, shapes 12–28 dp, tonal elevation (not heavy shadows), meaningful motion, dark mode that is *designed* (not inverted), edge-to-edge with correct insets (`Scaffold` + `innerPadding`, `WindowInsets`).

### 11.2 Components
Material 3: `Scaffold`, `TopAppBar`/`LargeTopAppBar` with scroll behaviour, `NavigationBar` (≤ 5 items), `ModalBottomSheet`, `Card`/`ElevatedCard`, `FilledTonalButton`, `SegmentedButton`, `Snackbar` for feedback, `ProgressIndicator` for loading (skeleton/shimmer is nicer for lists), `Switch`, `Slider`. Empty states get an icon + sentence + action.

### 11.3 Icons
- Default: `androidx.compose.material:material-icons-extended`, **Rounded** style (`Icons.Rounded.*`) — R8 strips unused icons.
- Custom marks: author as VectorDrawable XML / `ImageVector`. Never use emoji as UI icons. Never use PNG for icons.
- Every icon gets a `contentDescription` (or `null` if purely decorative).

### 11.4 Fonts
- **Bundle** fonts in `res/font` (lowercase_underscore names); do **not** use Downloadable Fonts (need Google Play services + network).
- Modern Latin choices (all SIL OFL): **Inter**, **Plus Jakarta Sans**, **Outfit**, **Manrope**. Persian/Arabic: **Vazirmatn** (OFL). Use 3–4 static weights (Regular, Medium, SemiBold, Bold) to keep size small.
- Get the TTFs from the font's official GitHub release (use the GitHub API/raw URL if the network allows); if you can't fetch them, ship with `FontFamily.Default` and tell the user. Credit the font and its licence in the README.
- Typography scale: use Material `Typography`; body ≥ 16 sp; line-height ≈ 1.4–1.6; respect user font scaling (use `sp`, test layouts that wrap).

### 11.5 Persian / Arabic / RTL (when requested in Phase A)
- `android:supportsRtl="true"` (already set); use `start/end` not `left/right`; Compose mirrors layouts automatically.
- Provide `values-fa/strings.xml`; set `resourceConfigurations += listOf("en","fa")`.
- Use the Vazirmatn font family for Persian text; format numbers with `NumberFormat.getInstance(Locale("fa"))` when the user wants Persian digits.
- Directional icons (back arrows, chevrons) must mirror: use `Icons.AutoMirrored.Rounded.*`.
- Mixed-direction text: let Compose's bidi handle it; don't hand-insert RLM characters unless needed.
- Calendar: if the user wants Jalali dates, implement conversion in a small pure-Kotlin utility (no heavy library) or ask.

### 11.6 Accessibility (cheap, mandatory)
Touch targets ≥ 48 dp; text contrast ≥ 4.5:1; meaningful `contentDescription`; don't convey state by color alone; support system font size and dark mode.

---

## 12. The app icon & startup experience

### 12.1 Icon concept
A **modern, background-free glyph** — a bold, simple, original symbol with soft gradient fill, no photo-realism, no text, no square tile. (The user explicitly wants no background plate.) Never copy an existing brand/character/logo; design an original mark that fits the app's purpose.

### 12.2 Adaptive icon with a transparent background (API 26+)

`res/mipmap-anydpi-v26/ic_launcher.xml` and an identical `ic_launcher_round.xml`:
```xml
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />
</adaptive-icon>
```
Add to `res/values/colors.xml`: `<color name="ic_launcher_background">#00000000</color>` (fully transparent).

`res/drawable/ic_launcher_foreground.xml` — 108×108 canvas, **keep the artwork inside the central 66×66 (coordinates 21–87)** so no launcher mask clips it. Replace the diamond with the original mark:
```xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:aapt="http://schemas.android.com/aapt"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:pathData="M54,26 L82,54 L54,82 L26,54 Z">
        <aapt:attr name="android:fillColor">
            <gradient android:startX="26" android:startY="26" android:endX="82" android:endY="82">
                <item android:offset="0" android:color="#FF7C4DFF" />
                <item android:offset="1" android:color="#FF00B0FF" />
            </gradient>
        </aapt:attr>
    </path>
</vector>
```
`res/drawable/ic_launcher_monochrome.xml` — same silhouette, single flat color (used by Android 13+ themed icons):
```xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#FF000000" android:pathData="M54,26 L82,54 L54,82 L26,54 Z" />
</vector>
```
Caveat to tell the user: a transparent adaptive background renders as a floating glyph on most launchers; some launchers (e.g. certain OEM skins) draw their own backing plate.

### 12.3 If `minSdk` < 26
Adaptive icons need API 26. Also supply a legacy PNG `res/mipmap-xxxhdpi/ic_launcher.png` (192×192, transparent) and `ic_launcher_round.png` (render the vector with Pillow/rsvg/ImageMagick if available; otherwise raise `minSdk` to 26 after asking the user).

### 12.4 Startup
Android 12+ shows the system splash: it uses `windowSplashScreenAnimatedIcon` (the foreground vector) on `splash_bg` (white / near-black in night). `core-splashscreen` back-ports it. Keep launch time minimal; to hold the splash while loading real data, use `splashScreen.setKeepOnScreenCondition { !viewModel.ready }` for at most a few hundred ms.

---

## 13. `AGENTS.md` — the project memory (create in Phase B, update every phase)

opencode reads `AGENTS.md` at the repo root automatically, so future sessions and other agents start informed. Template:

```markdown
# AGENTS.md — <App Name>

## Identity (never change)
- applicationId: `com.example.app`
- Signing: key exists in GitHub Secrets (KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_ALIAS, KEY_PASSWORD). Public fingerprint (SHA-256): `<hex>`.
- Key backup given to user: yes (YYYY-MM-DD)   ← no passwords here, ever

## Non-negotiable rules
1. Never generate, replace or commit a keystore. Run `ghx.py secrets OWNER/REPO` first thing each session.
2. No debug builds. Releases only, only when the user asks, tag vX.Y.Z == VERSION_NAME in gradle.properties.
3. Never change applicationId, signing config, CI guards, or reuse/move a tag.
4. Ask the user before each change batch; report after.

## Current state
- Latest release: vX.Y.Z (date). Next planned: …
- Stack: Kotlin <ver>, Compose BOM <ver>, AGP <ver>, Gradle <ver>, minSdk <n>, targetSdk <n>
- Languages: …   Fonts: …   Permissions: …

## Architecture notes
<5–10 lines: modules, navigation, storage, key classes>

## Decisions taken without asking
<list, dated>

## TODO / ideas the user mentioned
<list>
```

---

## 14. Documentation rules — README, release notes, changelog

### 14.1 The honesty contract
Every sentence must be **verifiable in the repo**. Forbidden: invented features, fake download counts, imaginary screenshots/URLs/emails, made-up licences, marketing fluff ("revolutionary", "blazing fast"), lorem ipsum, `TODO` left in published docs, features "coming soon" that nobody asked for. If you don't know → ask the user or omit.
Facts must come from: manifest (permissions, minSdk), `libs.versions.toml` (stack), `gradle.properties` (version), code (features), the user (name, author, licence, contact).
Screenshots: only include real ones the user provided. Otherwise omit the section.

### 14.2 README structure (fill every section from facts)
```markdown
<p align="center"><img src="docs/icon.png" width="96" alt="<App Name> icon"></p>
# <App Name>
<One honest sentence: what it does and for whom.>

[Download latest release](https://github.com/OWNER/REPO/releases/latest) · Android <minSdk human name>+ · <language list>

## Features
- <only features that exist in the code today>

## Download & install
1. Open the [latest release](…/releases/latest) and download the APK:
   - `…-universal.apk` – works on every device
   - `…-arm64-v8a.apk` – most modern phones; `…-armeabi-v7a.apk` – older 32-bit phones *(only when those files are published)*
2. Allow "Install unknown apps" for your browser/file manager when Android asks.
3. Open the APK and install. Updating later: install the newer APK over the old one – your data is kept.
Optional: verify the file with `SHA256SUMS.txt`.

## Requirements & permissions
- Android <version>+ (API <minSdk>)
- Permissions: <each permission from the manifest + the reason in plain words, or "None">

## Privacy
<What data is stored/sent, derived from code. If fully offline: say so.>

## Build
Releases are built by GitHub Actions (`.github/workflows/release.yml`) and signed with the project's release key. To build locally: JDK 17 + Gradle <ver>, then `gradle :app:assembleRelease` (unsigned unless you provide your own keystore via env vars).

## Tech stack
Kotlin <ver> · Jetpack Compose (BOM <ver>) · Material 3 · <only the libraries really used>

## Credits
<Fonts + licences (e.g. Vazirmatn – SIL OFL 1.1), libraries with notable licences>

## License
<exactly what the user chose, with a LICENSE file if applicable>

© <year> <author/owner name given by the user>
```
Put a PNG of the icon in `docs/icon.png` only if you can render it; otherwise omit that line.

### 14.3 CHANGELOG.md (Keep a Changelog)
```markdown
# Changelog
## [1.3.0] - 2026-MM-DD
### Added
- …
### Changed
- …
### Fixed
- …
```
Newest first. Dates in ISO. Same content as the release notes.

### 14.4 Release notes file `.github/release-notes/vX.Y.Z.md`
```markdown
## What's new in vX.Y.Z
### ✨ Added
- <plain-language item>
### 🔧 Improved
- …
### 🐞 Fixed
- …
### ⚠️ Upgrade notes
- Install over the previous version; your data is preserved.   <!-- or exact migration notes -->

**Full changelog:** https://github.com/OWNER/REPO/compare/vPREV...vX.Y.Z
```
First release: a short "Initial release" with the real feature list instead of a compare link. Omit empty sections. Write for end users, in English (add the user's language too if they want a bilingual release). The workflow appends the download table and checksum note automatically — don't duplicate it.

---

## 15. Quick command cheat-sheet

```bash
export GITHUB_TOKEN=…                      # session only
T=~/shen-tools/ghx.py ; R=OWNER/REPO
python3 $T whoami
python3 $T tree $R                          # what's in the repo
python3 $T cat  $R app/build.gradle.kts     # read a file
python3 $T commit $R main "feat: …" --file ./MainActivity.kt=app/src/main/java/com/example/app/MainActivity.kt
python3 $T commit $R main "chore: scaffold" --dir ~/shen-work/<slug>
python3 $T wait   $R <sha> --workflow verify.yml
python3 $T dispatch $R verify.yml --input dry_run=true
python3 $T tag    $R v1.0.0 --sha <sha>
python3 $T wait   $R <sha> --workflow release.yml
python3 $T release $R v1.0.0
python3 $T secrets $R                       # names only; run every session
```

## 16. Definition of Done

**Bootstrap done:** repo exists · scaffold compiles · 4 secrets + 2 variables set · user holds the key backup · dry-run workflow green · `AGENTS.md` written.
**Batch done:** user approved the batch · self-review passed · one clean commit · `verify.yml` green · report sent.
**Release done:** user approved version · version bumped in `gradle.properties` · notes + changelog + README accurate · tag = `vX.Y.Z` on the verified commit · `release.yml` green · release page checked (files, names, notes, checksums) · user received the link and a short summary · `AGENTS.md` updated.

## 17. Absolute prohibitions (print this in your head)

✖ generating a second keystore · ✖ committing/logging a keystore, password, or token · ✖ debug APKs · ✖ releasing without the user's OK · ✖ changing `applicationId` · ✖ retagging/deleting published tags · ✖ weakening CI guards · ✖ inventing library versions or APIs · ✖ unverified README claims · ✖ giant unreviewed rewrites · ✖ endless fix loops (stop after 5 identical failures and ask) · ✖ GMS-only or tracking SDKs without being asked.

---

# Appendix A — `ghx.py` (save as `~/shen-tools/ghx.py`, outside the project)

```python
#!/usr/bin/env python3
"""ghx.py - tiny GitHub toolbox for Android build agents (SHΞN Portable Android Build Skill).

Python 3.8+, standard library only (PyNaCl is needed only for the `secret` command).
The token is read from the GITHUB_TOKEN environment variable. NEVER pass it as an argument.

Commands
  whoami                                   show token owner + scopes
  newrepo   NAME [--public] [--desc TXT]   create repo (auto_init, so the first commit exists)
  tree      OWNER/REPO [--ref main]        list files in the repo
  cat       OWNER/REPO PATH [--ref main]   print a file from the repo
  commit    OWNER/REPO BRANCH "msg" [--dir DIR] [--file LOCAL=REMOTE]... [--delete REMOTE]...
                                           ONE atomic commit for many files (text and binary)
  tag       OWNER/REPO TAG [--sha SHA | --branch main]    create a lightweight tag
  secret    OWNER/REPO NAME (--value-env VAR | --from-file PATH)   set an Actions secret
  var       OWNER/REPO NAME VALUE          create/update an Actions variable
  secrets   OWNER/REPO                     list secret NAMES and variables
  dispatch  OWNER/REPO WORKFLOW_FILE [--ref main] [--input k=v]...  run a workflow manually
  wait      OWNER/REPO SHA [--workflow release.yml] [--timeout 2400]  wait for runs, print failures
  release   OWNER/REPO TAG                 show release, assets and notes
"""
import argparse
import base64
import fnmatch
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

API = "https://api.github.com"
TOKEN = os.environ.get("GITHUB_TOKEN", "").strip()
EXCLUDE_DIRS = {".git", "build", ".gradle", ".idea", ".kotlin", ".cxx", "__pycache__", "node_modules"}
FORBIDDEN = ["*.jks", "*.keystore", "*.p12", "*.pfx", "*.pem", "*.key",
             "local.properties", "keystore.properties", ".env", ".env.*"]
FAIL_PAT = re.compile(r"(e: |error:|ERROR|FAILURE|What went wrong|Caused by|Could not|"
                      r"Unresolved|AAPT|Execution failed|Exception|::error)")


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


_OPENER = urllib.request.build_opener(_NoRedirect)


def die(msg, code=1):
    print("ERROR: " + msg, file=sys.stderr)
    sys.exit(code)


def q(s):
    return urllib.parse.quote(s, safe="/")


def _request(method, url, body=None, auth=True):
    req = urllib.request.Request(url, method=method)
    if auth:
        if not TOKEN:
            die("GITHUB_TOKEN environment variable is not set")
        req.add_header("Authorization", "Bearer " + TOKEN)
        req.add_header("Accept", "application/vnd.github+json")
        req.add_header("X-GitHub-Api-Version", "2022-11-28")
    req.add_header("User-Agent", "shen-ghx")
    data = None
    if body is not None:
        data = json.dumps(body).encode()
        req.add_header("Content-Type", "application/json")
    last = None
    for attempt in range(3):
        try:
            with _OPENER.open(req, data=data, timeout=120) as r:
                return r.status, r.read(), r.headers
        except urllib.error.HTTPError as e:  # also raised for 3xx because redirects are disabled
            if e.code in (500, 502, 503, 504) and attempt < 2:
                time.sleep(2 * (attempt + 1))
                continue
            return e.code, e.read(), e.headers
        except urllib.error.URLError as e:
            last = e
            time.sleep(2 * (attempt + 1))
    die("network error: %s" % last)


def api(method, path, body=None, allow=()):
    status, raw, headers = _request(method, API + path, body)
    text = raw.decode("utf-8", "replace")
    if status >= 400 and status not in allow:
        hint = ""
        if "workflow" in text.lower():
            hint = "  (token needs the 'workflow' scope / 'Workflows: write' permission)"
        die("%s %s -> HTTP %s: %s%s" % (method, path, status, text[:500], hint))
    try:
        data = json.loads(text) if text.strip() else {}
    except ValueError:
        data = {"raw": text}
    return status, data, headers


# ----------------------------------------------------------------------------- commands
def cmd_whoami(a):
    _, d, h = api("GET", "/user")
    print("login:", d.get("login"))
    print("classic scopes:", h.get("X-OAuth-Scopes") or "(fine-grained token or none reported)")


def cmd_newrepo(a):
    _, d, _ = api("POST", "/user/repos", {"name": a.name, "description": a.desc or "",
                                         "private": not a.public, "auto_init": True})
    print(d["full_name"], d["default_branch"], "private" if d["private"] else "public")


def cmd_tree(a):
    _, d, _ = api("GET", "/repos/%s/git/trees/%s?recursive=1" % (a.repo, q(a.ref)))
    for t in d.get("tree", []):
        if t["type"] == "blob":
            print("%8d  %s" % (t.get("size", 0), t["path"]))
    if d.get("truncated"):
        print("(listing truncated)")


def cmd_cat(a):
    _, d, _ = api("GET", "/repos/%s/contents/%s?ref=%s" % (a.repo, q(a.path), q(a.ref)))
    if isinstance(d, list) or d.get("encoding") != "base64":
        die("not a regular file, or too large for the contents API (use `tree`)")
    sys.stdout.buffer.write(base64.b64decode(d["content"]))


def _forbidden(name):
    base = os.path.basename(name)
    return any(fnmatch.fnmatch(base, p) for p in FORBIDDEN)


def cmd_commit(a):
    items = {}
    if a.dir:
        root = os.path.abspath(a.dir)
        for dp, dn, fn in os.walk(root):
            dn[:] = [d for d in dn if d not in EXCLUDE_DIRS]
            for f in fn:
                local = os.path.join(dp, f)
                items[os.path.relpath(local, root).replace(os.sep, "/")] = local
    for spec in a.file or []:
        local, _, remote = spec.partition("=")
        if not remote:
            die("--file must look like LOCAL=REMOTE, got: " + spec)
        items[remote.lstrip("/")] = local
    for remote, local in items.items():
        if _forbidden(remote) or _forbidden(local):
            die("refusing to upload a secret-like file: %s (keystores/tokens never go into the repo)" % remote)
        if not os.path.isfile(local):
            die("missing local file: " + local)

    _, ref, _ = api("GET", "/repos/%s/git/ref/heads/%s" % (a.repo, q(a.branch)))
    parent = ref["object"]["sha"]
    _, pc, _ = api("GET", "/repos/%s/git/commits/%s" % (a.repo, parent))
    entries = []
    for remote, local in sorted(items.items()):
        with open(local, "rb") as fh:
            content = base64.b64encode(fh.read()).decode()
        _, blob, _ = api("POST", "/repos/%s/git/blobs" % a.repo, {"content": content, "encoding": "base64"})
        mode = "100755" if (remote.endswith("gradlew") or remote.endswith(".sh")) else "100644"
        entries.append({"path": remote, "mode": mode, "type": "blob", "sha": blob["sha"]})
    for remote in a.delete or []:
        entries.append({"path": remote.lstrip("/"), "mode": "100644", "type": "blob", "sha": None})
    if not entries:
        die("nothing to commit")
    _, tree, _ = api("POST", "/repos/%s/git/trees" % a.repo, {"base_tree": pc["tree"]["sha"], "tree": entries})
    _, c, _ = api("POST", "/repos/%s/git/commits" % a.repo,
                  {"message": a.message, "tree": tree["sha"], "parents": [parent]})
    api("PATCH", "/repos/%s/git/refs/heads/%s" % (a.repo, q(a.branch)), {"sha": c["sha"]})
    print(c["sha"])


def cmd_tag(a):
    sha = a.sha
    if not sha:
        _, d, _ = api("GET", "/repos/%s/git/ref/heads/%s" % (a.repo, q(a.branch)))
        sha = d["object"]["sha"]
    api("POST", "/repos/%s/git/refs" % a.repo, {"ref": "refs/tags/" + a.tag, "sha": sha})
    print(sha)


def cmd_secret(a):
    try:
        from nacl import encoding, public
    except ImportError:
        die("PyNaCl is not installed. Alternatives: `gh secret set`, `pip install pynacl` (if the network allows), "
            "or ask the user to add the secret in Settings > Secrets and variables > Actions.")
    if a.value_env:
        value = os.environ.get(a.value_env)
        if value is None:
            die("environment variable %s is not set" % a.value_env)
    else:
        with open(a.from_file, "r") as fh:
            value = fh.read().rstrip("\r\n")
    _, pk, _ = api("GET", "/repos/%s/actions/secrets/public-key" % a.repo)
    box = public.SealedBox(public.PublicKey(pk["key"].encode(), encoding.Base64Encoder()))
    enc = base64.b64encode(box.encrypt(value.encode())).decode()
    api("PUT", "/repos/%s/actions/secrets/%s" % (a.repo, a.name), {"encrypted_value": enc, "key_id": pk["key_id"]})
    print("secret %s set" % a.name)


def cmd_var(a):
    status, _, _ = api("POST", "/repos/%s/actions/variables" % a.repo,
                       {"name": a.name, "value": a.value}, allow=(409, 422))
    if status in (409, 422):
        api("PATCH", "/repos/%s/actions/variables/%s" % (a.repo, a.name), {"name": a.name, "value": a.value})
    print("variable %s set" % a.name)


def cmd_secrets(a):
    _, s, _ = api("GET", "/repos/%s/actions/secrets?per_page=100" % a.repo)
    _, v, _ = api("GET", "/repos/%s/actions/variables?per_page=100" % a.repo)
    print("secrets:", ", ".join(x["name"] for x in s.get("secrets", [])) or "(none)")
    for x in v.get("variables", []):
        print("variable: %s = %s" % (x["name"], x["value"]))


def cmd_dispatch(a):
    inputs = dict(kv.split("=", 1) for kv in (a.input or []))
    api("POST", "/repos/%s/actions/workflows/%s/dispatches" % (a.repo, a.workflow), {"ref": a.ref, "inputs": inputs})
    _, d, _ = api("GET", "/repos/%s/git/ref/heads/%s" % (a.repo, q(a.ref)))
    print(d["object"]["sha"])


def _job_log(repo, job_id):
    status, raw, headers = _request("GET", "%s/repos/%s/actions/jobs/%s/logs" % (API, repo, job_id))
    if status in (301, 302, 303, 307, 308):
        status, raw, headers = _request("GET", headers["Location"], auth=False)
    return raw.decode("utf-8", "replace") if status < 400 else ""


def _report_failure(repo, run):
    _, d, _ = api("GET", "/repos/%s/actions/runs/%s/jobs?per_page=50" % (repo, run["id"]))
    for job in d.get("jobs", []):
        if job.get("conclusion") not in ("failure", "cancelled", "timed_out"):
            continue
        print("\n=== FAILED JOB: %s ===" % job["name"])
        for st in job.get("steps", []):
            if st.get("conclusion") == "failure":
                print("failed step:", st["name"])
        lines = [re.sub(r"^\d{4}-\d\d-\d\dT[\d:.]+Z ", "", ln) for ln in _job_log(repo, job["id"]).splitlines()]
        print("--- key lines ---")
        print("\n".join([ln for ln in lines if FAIL_PAT.search(ln)][:60]))
        print("--- last 40 lines ---")
        print("\n".join(lines[-40:]))


def cmd_wait(a):
    start = time.time()
    while True:
        _, d, _ = api("GET", "/repos/%s/actions/runs?head_sha=%s&per_page=30" % (a.repo, a.sha))
        runs = d.get("workflow_runs", [])
        if a.workflow:
            runs = [r for r in runs if os.path.basename(r.get("path", "")) == a.workflow]
        elapsed = int(time.time() - start)
        if not runs:
            print("[%ss] no run yet" % elapsed, flush=True)
            if elapsed > a.appear:
                print("No workflow run appeared. Check: is the workflow YAML valid, does its trigger match "
                      "(tag pattern / branch), are Actions enabled, does the token have the workflow scope?")
                sys.exit(3)
        else:
            print("[%ss] " % elapsed + " | ".join(
                "%s: %s%s" % (r["name"], r["status"], "/" + r["conclusion"] if r.get("conclusion") else "")
                for r in runs), flush=True)
            if all(r["status"] == "completed" for r in runs):
                break
        if elapsed > a.timeout:
            die("timeout while waiting for the run", 4)
        time.sleep(15)
    bad = [r for r in runs if r.get("conclusion") != "success"]
    for r in bad:
        print(r["html_url"])
        _report_failure(a.repo, r)
    if not bad:
        print("ALL RUNS SUCCEEDED")
    sys.exit(1 if bad else 0)


def cmd_release(a):
    _, d, _ = api("GET", "/repos/%s/releases/tags/%s" % (a.repo, a.tag))
    print(d["html_url"], "| draft:", d["draft"], "| prerelease:", d["prerelease"])
    for x in d.get("assets", []):
        print("  %s  %.1f MB  %s" % (x["name"], x["size"] / 1048576.0, x["browser_download_url"]))
    print("--- notes ---")
    print(d.get("body") or "")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sp = p.add_subparsers(dest="cmd", required=True)

    def add(name, fn, *args):
        s = sp.add_parser(name)
        for spec, kw in args:
            s.add_argument(*spec, **kw)
        s.set_defaults(fn=fn)

    R = (["repo"], {})
    add("whoami", cmd_whoami)
    add("newrepo", cmd_newrepo, (["name"], {}), (["--public"], {"action": "store_true"}), (["--desc"], {}))
    add("tree", cmd_tree, R, (["--ref"], {"default": "main"}))
    add("cat", cmd_cat, R, (["path"], {}), (["--ref"], {"default": "main"}))
    add("commit", cmd_commit, R, (["branch"], {}), (["message"], {}), (["--dir"], {}),
        (["--file"], {"action": "append"}), (["--delete"], {"action": "append"}))
    add("tag", cmd_tag, R, (["tag"], {}), (["--sha"], {}), (["--branch"], {"default": "main"}))
    add("secret", cmd_secret, R, (["name"], {}), (["--value-env"], {}), (["--from-file"], {}))
    add("var", cmd_var, R, (["name"], {}), (["value"], {}))
    add("secrets", cmd_secrets, R)
    add("dispatch", cmd_dispatch, R, (["workflow"], {}), (["--ref"], {"default": "main"}),
        (["--input"], {"action": "append"}))
    add("wait", cmd_wait, R, (["sha"], {}), (["--workflow"], {}),
        (["--timeout"], {"type": int, "default": 2400}), (["--appear"], {"type": int, "default": 240}))
    add("release", cmd_release, R, (["tag"], {}))
    a = p.parse_args()
    if a.cmd == "secret" and not (a.value_env or a.from_file):
        die("secret needs --value-env VAR or --from-file PATH")
    a.fn(a)


if __name__ == "__main__":
    main()
```

# Appendix B — `.github/workflows/verify.yml`

```yaml
name: Verify

# Fast compile gate on every push to main (no APK, no debug build, no secrets).
# Manual run with dry_run=true performs a full signed release build and publishes NOTHING.

on:
  push:
    branches: [main]
    paths-ignore: ["**.md", ".github/release-notes/**"]
  workflow_dispatch:
    inputs:
      dry_run:
        description: "Full signed release dry-run (R8 + signing check), publishes nothing"
        type: boolean
        default: false

permissions:
  contents: read

concurrency:
  group: verify-${{ github.ref }}
  cancel-in-progress: true

env:
  GRADLE_VERSION: "8.11.1"

jobs:
  verify:
    runs-on: ubuntu-24.04
    timeout-minutes: 30
    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: ${{ env.GRADLE_VERSION }}

      - name: Fast compile gate
        if: ${{ !inputs.dry_run }}
        run: gradle :app:processReleaseResources :app:compileReleaseKotlin --build-cache --stacktrace

      - name: Decode keystore (dry-run only)
        if: ${{ inputs.dry_run }}
        env:
          KS_B64: ${{ secrets.KEYSTORE_BASE64 }}
        run: |
          set -euo pipefail
          [ -n "$KS_B64" ] || { echo "::error::KEYSTORE_BASE64 secret is missing"; exit 1; }
          printf '%s' "$KS_B64" | base64 -d > "$RUNNER_TEMP/release.jks"
          echo "KEYSTORE_PATH=$RUNNER_TEMP/release.jks" >> "$GITHUB_ENV"

      - name: Dry-run release build (dry-run only)
        if: ${{ inputs.dry_run }}
        env:
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
        run: gradle :app:assembleRelease --build-cache --stacktrace

      - name: Verify signature and identity (dry-run only)
        if: ${{ inputs.dry_run }}
        env:
          EXPECTED_SHA256: ${{ vars.SIGNING_CERT_SHA256 }}
          EXPECTED_APP_ID: ${{ vars.APP_ID }}
        run: |
          set -euo pipefail
          BT="$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)"
          want="$(echo "$EXPECTED_SHA256" | tr -d ': ' | tr 'A-Z' 'a-z')"
          for apk in app/build/outputs/apk/release/*.apk; do
            [ -f "$apk" ] || continue
            got="$("$BT/apksigner" verify --print-certs "$apk" | sed -n 's/^Signer #1 certificate SHA-256 digest: //p' | tr -d ':' | tr 'A-Z' 'a-z')"
            [ "$got" = "$want" ] || { echo "::error::Wrong signing key on $apk"; exit 1; }
            pkg="$("$BT/aapt2" dump badging "$apk" | sed -n "s/^package: name='\([^']*\)'.*/\1/p")"
            [ "$pkg" = "$EXPECTED_APP_ID" ] || { echo "::error::applicationId '$pkg' != '$EXPECTED_APP_ID'"; exit 1; }
            echo "OK  $(basename "$apk")  $(du -h "$apk" | cut -f1)"
          done

      - name: Remove keystore from runner
        if: always()
        run: rm -f "$RUNNER_TEMP/release.jks"
```

# Appendix C — `.github/workflows/release.yml`

Edit only the two lines marked `(EDIT)` (`APP_NAME`, `APP_TITLE`). Everything else stays.

```yaml
name: Release

# Builds ONE signed release (no debug build), then publishes a GitHub Release.
# Trigger: push a tag like v1.2.0 (the tag MUST equal VERSION_NAME in gradle.properties).

on:
  push:
    tags: ["v[0-9]+.[0-9]+.[0-9]+"]
  workflow_dispatch:
    inputs:
      tag:
        description: "Release tag, e.g. v1.2.0 (must equal VERSION_NAME in gradle.properties)"
        required: true

permissions:
  contents: write

concurrency:
  group: release-${{ github.event.inputs.tag || github.ref_name }}
  cancel-in-progress: false

env:
  APP_NAME: MyApp            # file-name prefix: ASCII letters, digits, hyphen only  (EDIT)
  APP_TITLE: My App          # human title of the GitHub Release                      (EDIT)
  GRADLE_VERSION: "8.11.1"
  UNIVERSAL_MAX_MB: "25"     # if universal APK is bigger AND has native libs -> also publish per-ABI APKs
  TAG: ${{ github.event.inputs.tag || github.ref_name }}

jobs:
  build-and-release:
    runs-on: ubuntu-24.04
    timeout-minutes: 40
    steps:
      - uses: actions/checkout@v4

      - name: Validate tag, version and notes
        env:
          GH_TOKEN: ${{ github.token }}
        run: |
          set -euo pipefail
          [[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "::error::Bad tag '$TAG' (expected vMAJOR.MINOR.PATCH)"; exit 1; }
          VERSION="${TAG#v}"
          FILE_VERSION="$(grep -E '^VERSION_NAME=' gradle.properties | cut -d= -f2 | tr -d '[:space:]')"
          [ "$VERSION" = "$FILE_VERSION" ] || { echo "::error::Tag $TAG does not match VERSION_NAME=$FILE_VERSION in gradle.properties"; exit 1; }
          [ -f ".github/release-notes/${TAG}.md" ] || { echo "::error::Missing .github/release-notes/${TAG}.md"; exit 1; }
          PREV="$(gh release list --limit 100 --json tagName -q '.[].tagName' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | grep -vx "$TAG" | sort -V | tail -1 || true)"
          if [ -n "$PREV" ] && [ "$(printf '%s\n%s\n' "$PREV" "$TAG" | sort -V | tail -1)" != "$TAG" ]; then
            echo "::error::Version must increase: previous release is $PREV, new tag is $TAG"; exit 1
          fi
          echo "Releasing $TAG (previous: ${PREV:-none})"

      - name: Decode signing keystore
        env:
          KS_B64: ${{ secrets.KEYSTORE_BASE64 }}
          KS_PW: ${{ secrets.KEYSTORE_PASSWORD }}
          K_ALIAS: ${{ secrets.KEY_ALIAS }}
          K_PW: ${{ secrets.KEY_PASSWORD }}
        run: |
          set -euo pipefail
          for v in KS_B64 KS_PW K_ALIAS K_PW; do
            [ -n "${!v}" ] || { echo "::error::Signing secret behind $v is missing - refusing to build an unsigned APK."; exit 1; }
          done
          printf '%s' "$KS_B64" | base64 -d > "$RUNNER_TEMP/release.jks"
          echo "KEYSTORE_PATH=$RUNNER_TEMP/release.jks" >> "$GITHUB_ENV"

      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: ${{ env.GRADLE_VERSION }}

      - name: Build signed release APKs
        env:
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
        run: gradle :app:assembleRelease --build-cache --stacktrace

      - name: Verify signature and app identity
        env:
          EXPECTED_SHA256: ${{ vars.SIGNING_CERT_SHA256 }}
          EXPECTED_APP_ID: ${{ vars.APP_ID }}
        run: |
          set -euo pipefail
          if [ -z "$EXPECTED_SHA256" ] || [ -z "$EXPECTED_APP_ID" ]; then
            echo "::error::Repository variables SIGNING_CERT_SHA256 and APP_ID must be set"; exit 1
          fi
          BT="$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)"
          want="$(echo "$EXPECTED_SHA256" | tr -d ': ' | tr 'A-Z' 'a-z')"
          count=0
          for apk in app/build/outputs/apk/release/*.apk; do
            [ -f "$apk" ] || continue
            got="$("$BT/apksigner" verify --print-certs "$apk" | sed -n 's/^Signer #1 certificate SHA-256 digest: //p' | tr -d ':' | tr 'A-Z' 'a-z')"
            [ "$got" = "$want" ] || { echo "::error::$apk is signed with an UNEXPECTED key ($got). Updates would break. Aborting."; exit 1; }
            pkg="$("$BT/aapt2" dump badging "$apk" | sed -n "s/^package: name='\([^']*\)'.*/\1/p")"
            [ "$pkg" = "$EXPECTED_APP_ID" ] || { echo "::error::applicationId is '$pkg' but must stay '$EXPECTED_APP_ID'"; exit 1; }
            count=$((count+1))
          done
          [ "$count" -gt 0 ] || { echo "::error::No APK found"; exit 1; }
          echo "Signature and applicationId verified on $count APK(s)."

      - name: Prepare release assets
        run: |
          set -euo pipefail
          SRC=app/build/outputs/apk/release
          OUT=release-assets
          mkdir -p "$OUT"
          ls -lh "$SRC"
          UNI=""
          for f in "$SRC/app-universal-release.apk" "$SRC/app-release.apk"; do
            if [ -f "$f" ]; then UNI="$f"; break; fi
          done
          [ -n "$UNI" ] || { echo "::error::No universal APK was produced"; exit 1; }
          NAME="${APP_NAME}-${TAG}"
          cp "$UNI" "$OUT/${NAME}-universal.apk"
          HAS_NATIVE="$(unzip -l "$UNI" | grep -c 'lib/.*\.so$' || true)"
          SIZE_MB=$(( $(stat -c%s "$UNI") / 1048576 ))
          echo "universal: ${SIZE_MB} MB, native libs: ${HAS_NATIVE}"
          if [ "$HAS_NATIVE" -gt 0 ] && [ "$SIZE_MB" -gt "$UNIVERSAL_MAX_MB" ]; then
            for abi in arm64-v8a armeabi-v7a; do
              if [ -f "$SRC/app-${abi}-release.apk" ]; then cp "$SRC/app-${abi}-release.apk" "$OUT/${NAME}-${abi}.apk"; fi
            done
          fi
          ( cd "$OUT" && sha256sum ./*.apk | sed 's# \./# #' > SHA256SUMS.txt )
          {
            cat ".github/release-notes/${TAG}.md"
            echo
            echo "### Which file do I download?"
            echo
            echo "| File | Size | Use it on |"
            echo "|---|---|---|"
            for f in "$OUT"/*.apk; do
              b="$(basename "$f")"; s="$(du -h "$f" | cut -f1)"
              case "$b" in
                *universal*)   u="Any device (works everywhere)";;
                *arm64-v8a*)   u="Most phones made after 2017 (64-bit ARM)";;
                *armeabi-v7a*) u="Older 32-bit ARM phones";;
                *)             u="-";;
              esac
              echo "| \`$b\` | $s | $u |"
            done
            echo
            echo "Verify downloads with \`SHA256SUMS.txt\`."
          } > "$RUNNER_TEMP/notes.md"
          ls -lh "$OUT"

      - name: Publish GitHub Release
        env:
          GH_TOKEN: ${{ github.token }}
        run: |
          set -euo pipefail
          if gh release view "$TAG" >/dev/null 2>&1; then
            gh release upload "$TAG" release-assets/* --clobber
            gh release edit "$TAG" --title "${APP_TITLE} ${TAG}" --notes-file "$RUNNER_TEMP/notes.md"
          else
            gh release create "$TAG" release-assets/* \
              --title "${APP_TITLE} ${TAG}" \
              --notes-file "$RUNNER_TEMP/notes.md" \
              --target "$GITHUB_SHA" --latest
          fi

      - name: Keep R8 mapping file (for de-obfuscating crash traces)
        uses: actions/upload-artifact@v4
        with:
          name: mapping-${{ env.TAG }}
          path: app/build/outputs/mapping/release/mapping.txt
          if-no-files-found: ignore
          retention-days: 90

      - name: Remove keystore from runner
        if: always()
        run: rm -f "$RUNNER_TEMP/release.jks"
```

---

<div align="center">

**SHΞN™ · Portable Android Build Skill · v1.0.0**
Strategist: SHΞЯVIN™ · © 2026 SHΞЯVIN™ — SHΞN™. All rights reserved.

☬Exclusive SHΞN™ made

</div>
