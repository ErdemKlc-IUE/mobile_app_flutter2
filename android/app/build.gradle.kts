import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase Crashlytics: google-services.json eklenene kadar Firebase pasif kalır
// ve derleme bu dosya olmadan da başarılı olur.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

val keystoreProperties = Properties().apply {
    val keystorePropertiesFile = rootProject.file("key.properties")
    if (keystorePropertiesFile.exists()) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}

fun signingValue(primaryKey: String, legacyKey: String): String {
    return keystoreProperties.getProperty(primaryKey)
        ?: keystoreProperties.getProperty(legacyKey)
        ?: (project.findProperty(primaryKey) as? String)
        ?: (project.findProperty(legacyKey) as? String)
        ?: System.getenv(primaryKey)
        ?: System.getenv(legacyKey)
        ?: ""
}

android {
    namespace = "tr.com.onlinepdks.mobile"
    // permission_handler 13 en az API 37 ile derleme istiyor
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications zamanlanmış bildirimler için desugaring istiyor
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
    }

    defaultConfig {
        applicationId = "tr.com.onlinepdks.mobile"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            storeFile = file(signingValue("storeFile", "RELEASE_STORE_FILE").ifBlank { "keystore.jks" })
            storePassword = signingValue("storePassword", "RELEASE_STORE_PASSWORD")
            keyAlias = signingValue("keyAlias", "RELEASE_KEY_ALIAS")
            keyPassword = signingValue("keyPassword", "RELEASE_KEY_PASSWORD")
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
    // local_auth için AppCompat tema
    implementation("androidx.appcompat:appcompat:1.7.1")
}
