import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun resolveSigningValue(propKey: String, envKey: String): String? {
    val propVal = keystoreProperties.getProperty(propKey)?.trim()
    if (!propVal.isNullOrEmpty()) return propVal
    val envVal = System.getenv(envKey)?.trim()
    return if (!envVal.isNullOrEmpty()) envVal else null
}

val releaseStoreFilePath = resolveSigningValue("storeFile", "RINARI_KEYSTORE_PATH")
val releaseStorePassword = resolveSigningValue("storePassword", "RINARI_KEYSTORE_PASSWORD")
val releaseKeyAlias = resolveSigningValue("keyAlias", "RINARI_KEY_ALIAS")
val releaseKeyPassword = resolveSigningValue("keyPassword", "RINARI_KEY_PASSWORD")
val releaseKeystoreFile = releaseStoreFilePath?.let { rootProject.file(it) }
val hasValidReleaseSigning = releaseKeystoreFile != null &&
    releaseKeystoreFile.exists() &&
    releaseStorePassword != null &&
    releaseKeyAlias != null &&
    releaseKeyPassword != null

android {
    namespace = "com.example.rinari_app"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // NOTE [SEC-H-02]: Placeholder applicationId retained ONLY for debug/local verification until
        // product owner ratifies final applicationId. Release builds are explicitly blocked below.
        applicationId = "com.example.rinari_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasValidReleaseSigning) {
            create("release") {
                storeFile = releaseKeystoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // [SEC-H-02] Strictly disallow debug signing fallback on release builds.
            signingConfig = signingConfigs.findByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

gradle.taskGraph.whenReady {
    val triggersReleaseBuild = allTasks.any { task ->
        task.name.endsWith("Release") &&
            (task.name.startsWith("assemble") ||
                task.name.startsWith("bundle") ||
                task.name.startsWith("package") ||
                task.name.startsWith("sign") ||
                task.name.startsWith("minify") ||
                task.name.startsWith("lintVital"))
    }
    if (triggersReleaseBuild) {
        val currentAppId = android.defaultConfig.applicationId.orEmpty()
        if (currentAppId.isBlank() || currentAppId.startsWith("com.example.")) {
            throw GradleException(
                "SECURITY_BLOCKER [SEC-H-02]: Release build blocked because applicationId '$currentAppId' is still a placeholder. Ratify a production applicationId first.",
            )
        }
        if (!hasValidReleaseSigning) {
            throw GradleException(
                "SECURITY_BLOCKER [SEC-H-02]: Release build blocked because production signing config is missing. Provide android/key.properties or RINARI_KEYSTORE_* env vars (debug signing fallback is disabled).",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
