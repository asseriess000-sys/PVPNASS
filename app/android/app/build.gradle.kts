plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

dependencies {
    implementation(files("libs/bridge.aar"))
    implementation("com.squareup.okhttp3:okhttp:4.12.1")
}

android {
    namespace = "online.pvpnass.client"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Package id утверждён в D14 (обратная запись домена pvpnass.online).
        applicationId = "online.pvpnass.client"
        // D3/D23: minSdk 24 (Android 7) — чтобы работало на старых телефонах;
        // targetSdk 35 (Android 15) — версия тестового Xiaomi 12.
        minSdk = 24
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    packaging {
        // Сжатые .so уменьшают размер загрузки каждого отдельного APK.
        jniLibs.useLegacyPackaging = true
    }

    signingConfigs {
        create("localRelease") {
            val home = file(System.getProperty("user.home") + "/.pvpnass-dev")
            storeFile = home.resolve("android-release.p12")
            val password = home.resolve("android-release.pass")
            if (password.exists()) storePassword = password.readText().trim()
            keyPassword = storePassword
            keyAlias = "pvpnass"
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            // Проверка в Actions всегда пользуется отдельным тестовым ключом.
            // Обычная сборка без ключа выпуска должна завершиться ошибкой.
            val testOnly = providers.gradleProperty("pvpnassCi").orNull == "test-only"
            signingConfig = signingConfigs.getByName(if (testOnly) "debug" else "localRelease")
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
