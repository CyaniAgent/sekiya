import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val sekiyaSigningPropertiesPath = System.getenv("SEKIYA_SIGNING_PROPERTIES")
val sekiyaSigningProperties = Properties().apply {
    sekiyaSigningPropertiesPath?.let { path ->
        val propertiesFile = file(path)
        if (propertiesFile.isFile) {
            propertiesFile.inputStream().use { input -> load(input) }
        }
    }
}

android {
    namespace = "dev.skono.sekiya"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.skono.sekiya"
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

    flavorDimensions += "surface"
    productFlavors {
        create("mobile") {
            dimension = "surface"
            manifestPlaceholders["appName"] = "Sekiya"
        }
        create("tv") {
            dimension = "surface"
            applicationIdSuffix = ".tv"
            manifestPlaceholders["appName"] = "Sekiya TV"
        }
    }

    buildTypes {
        debug {
            if (System.getenv("SEKIYA_ISOLATED_TEST") == "1") {
                applicationIdSuffix = ".verification"
            }
        }
        release {
            if (sekiyaSigningPropertiesPath != null && sekiyaSigningProperties.isNotEmpty()) {
                signingConfig = signingConfigs.create("sekiyaRelease") {
                    storeFile = file(sekiyaSigningProperties.getProperty("storeFile"))
                    storePassword = sekiyaSigningProperties.getProperty("storePassword")
                    keyAlias = sekiyaSigningProperties.getProperty("keyAlias")
                    keyPassword = sekiyaSigningProperties.getProperty("keyPassword")
                }
            }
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
