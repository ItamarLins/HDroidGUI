plugins {
    id("com.android.library")
}

dependencies {
    implementation("com.caverock:androidsvg-aar:1.4")
}

abstract class BuildHarbour : Exec() {
    @get:OutputDirectory
    abstract val generatedDirectory: DirectoryProperty
}

val nativeDir = layout.buildDirectory.dir("harbour")
val androidAbis = providers.gradleProperty("hdroidAbis")
    .orElse("arm64-v8a,armeabi-v7a,x86_64,x86").map { it.split(',') }
val jniLibs = nativeDir.map { it.dir("jniLibs-" + androidAbis.get().joinToString("-")) }
val sdkDirectory = androidComponents.sdkComponents.sdkDirectory
val letoSource = providers.environmentVariable("LETO_SOURCE").orElse("")
val sqlDrivers = providers.environmentVariable("HDROID_SQL_DRIVERS").orElse("PG,MY")
val sqlSdk = providers.environmentVariable("HDROID_SQL_SDK").orElse("")

val buildHarbour by tasks.registering(BuildHarbour::class) {
    val script = rootProject.file("scripts/build-harbour.sh")
    inputs.file(rootProject.file("scripts/harbour-revision.txt"))
    inputs.file(script)
    inputs.file(rootProject.file("scripts/build-openssl-android.sh"))
    inputs.file(rootProject.file("scripts/build-sql-clients-android.sh"))
    inputs.file(rootProject.file("scripts/patch-sddpg-android.py"))
    inputs.dir(rootProject.file("scripts/harbour-extras"))
    inputs.dir(rootProject.file("src/prg"))
    inputs.dir(rootProject.file("src/include"))
    inputs.property("abis", androidAbis)
    inputs.property("letoSource", letoSource)
    inputs.property("sqlDrivers", sqlDrivers)
    inputs.property("sqlSdk", sqlSdk)
    if (sqlSdk.get().isNotEmpty()) {
        inputs.files(fileTree(sqlSdk.get()) { include("*/include/**", "*/lib/*.so") })
    }
    val leto = letoSource.get()
    if (leto.isNotEmpty()) {
        inputs.files(fileTree(leto) {
            include("include/**", "source/client/**", "source/common/**", "source/3rd/lz4/lib/**")
        })
    }
    generatedDirectory.set(jniLibs)
    outputs.dir(nativeDir.map { it.dir("host-${rootProject.file("scripts/harbour-revision.txt").readText().trim()}/bin") })
    doFirst {
        environment("ANDROID_HOME", sdkDirectory.get().asFile.absolutePath)
        environment("HDROID_NATIVE_BUILD_DIR", nativeDir.get().asFile.absolutePath)
        commandLine(listOf(script.absolutePath) + androidAbis.get())
    }
}

android {
    namespace = "su.harbour.hDroidGUI"
    compileSdk { version = release(37) }
    buildToolsVersion = "37.0.0"
    ndkVersion = "30.0.16248370"
    defaultConfig {
        minSdk = 24
        consumerProguardFiles("consumer-rules.pro")
        ndk.abiFilters.addAll(androidAbis.get())
    }
}

androidComponents.onVariants { variant ->
    variant.sources.jniLibs?.addGeneratedSourceDirectory(buildHarbour, BuildHarbour::generatedDirectory)
}
