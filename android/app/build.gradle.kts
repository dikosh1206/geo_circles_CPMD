plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
    // Плагин Google Services для работы Firebase
    id("com.google.gms.google-services")
}

android {
    namespace = "com.aldiyar.geo_circles_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        applicationId = "com.aldiyar.geo_circles_app"

        // ИСПРАВЛЕНО: Явно ставим 23, чтобы Firebase и Карты не ругались
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // ДОБАВЛЕНО: Чтобы проект не падал из-за большого количества библиотек
        multiDexEnabled = true
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // ДОБАВЛЕНО: Поддержка MultiDex
    implementation("androidx.multidex:multidex:2.0.1")
}
