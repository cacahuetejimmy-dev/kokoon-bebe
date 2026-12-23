plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "fr.kokoonbebe.montre"
    compileSdk = 37

    defaultConfig {
        // Même identifiant et même clé que l'appli du téléphone : c'est ce qui
        // autorise Android à les laisser échanger des données.
        applicationId = "fr.kokoonbebe.kokoon_bebe"
        minSdk = 30 // Wear OS 3
        targetSdk = 36
        versionCode = 1
        versionName = "1.0"
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    buildFeatures {
        compose = true
        buildConfig = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    signingConfigs {
        create("famille") {
            storeFile = file("../../android/app/kokoon-family.jks")
            storePassword = "kokoonfamille"
            keyAlias = "kokoon"
            keyPassword = "kokoonfamille"
        }
    }

    buildTypes {
        debug { signingConfig = signingConfigs.getByName("famille") }
        release {
            signingConfig = signingConfigs.getByName("famille")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
        }
    }
}

dependencies {
    implementation("androidx.activity:activity-compose:1.12.0")
    implementation("androidx.wear.compose:compose-foundation:1.7.2")
    implementation("androidx.wear.compose:compose-material3:1.7.2")
    implementation("androidx.wear.compose:compose-navigation:1.7.2")
    implementation("com.google.android.gms:play-services-wearable:20.0.1")
    // Tuile (glisser depuis le cadran) et raccourcis posés sur le cadran.
    implementation("androidx.wear.tiles:tiles:1.6.2")
    implementation("androidx.wear.protolayout:protolayout:1.4.2")
    implementation("androidx.wear.watchface:watchface-complications-data-source-ktx:1.3.0")
    implementation("androidx.concurrent:concurrent-futures:1.3.0")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.json:json:20250517")
    androidTestImplementation("androidx.test:runner:1.7.0")
    androidTestImplementation("androidx.test.ext:junit:1.3.0")
}
