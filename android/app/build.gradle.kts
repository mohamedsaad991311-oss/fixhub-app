import java.util.Properties
import java.io.FileInputStream
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val isReleaseBuild = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}

android {
    namespace = "com.fixhub.fixhub_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "28.2.13676358"

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.fixhub.fixhub_app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (isReleaseBuild) {
                if (!keystorePropertiesFile.exists()) {
                    throw GradleException(
                        "Missing android/key.properties! Refusing to fall back to debug signing for a release build."
                    )
                }

                val keyAliasProp = keystoreProperties.getProperty("keyAlias")?.trim()
                val keyPasswordProp = keystoreProperties.getProperty("keyPassword")?.trim()
                val storeFileProp = keystoreProperties.getProperty("storeFile")?.trim()
                val storePasswordProp = keystoreProperties.getProperty("storePassword")?.trim()

                if (keyAliasProp.isNullOrEmpty() ||
                    keyPasswordProp.isNullOrEmpty() ||
                    storeFileProp.isNullOrEmpty() ||
                    storePasswordProp.isNullOrEmpty()
                ) {
                    throw GradleException(
                        "One or more signing properties in android/key.properties are empty!"
                    )
                }

                val resolvedStoreFile = file(storeFileProp)
                if (!resolvedStoreFile.exists()) {
                    throw GradleException(
                        "Keystore file not found at: ${resolvedStoreFile.absolutePath}"
                    )
                }

                keyAlias = keyAliasProp
                keyPassword = keyPasswordProp
                storeFile = resolvedStoreFile
                storePassword = storePasswordProp
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.4")
}