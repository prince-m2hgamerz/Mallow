import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is read from app/android/key.properties, which is never
// committed. Both the properties file and the keystore are gitignored.
val signingPropertiesFile = rootProject.file("key.properties")
val signingProperties = Properties().apply {
    if (signingPropertiesFile.isFile) {
        signingPropertiesFile.inputStream().use { load(it) }
    }
}

android {
    namespace = "app.mallow.baby"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.mallow.baby"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (signingPropertiesFile.isFile) {
            create("release") {
                val storeFilePath = signingProperties.getProperty("storeFile")
                    ?: throw GradleException("key.properties is missing storeFile")
                val storePasswordValue = signingProperties.getProperty("storePassword")
                    ?: throw GradleException("key.properties is missing storePassword")
                val keyAliasValue = signingProperties.getProperty("keyAlias")
                    ?: throw GradleException("key.properties is missing keyAlias")
                val keyPasswordValue = signingProperties.getProperty("keyPassword")
                    ?: throw GradleException("key.properties is missing keyPassword")
                storeFile = rootProject.file(storeFilePath)
                storePassword = storePasswordValue
                keyAlias = keyAliasValue
                keyPassword = keyPasswordValue
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            signingConfig = if (signingPropertiesFile.isFile) {
                signingConfigs.getByName("release")
            } else {
                // Never fall back to the debug key for a release build.
                val releaseRequested = gradle.startParameter.taskNames.any {
                    it.contains("release", ignoreCase = true)
                }
                if (releaseRequested) {
                    throw GradleException(
                        "Release build requires app/android/key.properties " +
                            "and the Mallow release keystore. See README.md.",
                    )
                }
                // Keeps debug builds working on machines without the key.
                signingConfigs.getByName("debug")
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
