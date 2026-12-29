plugins {
    id("com.android.application")
}

android {
    namespace = "su.harbour.hDroidGUI.demo"
    compileSdk { version = release(37) }
    buildToolsVersion = "37.0.0"
    ndkVersion = "30.0.16248370"
    flavorDimensions += "example"
    buildFeatures { resValues = true }
    productFlavors {
        create("completa") {
            dimension = "example"
        }
        create("dbf") {
            dimension = "example"
            applicationIdSuffix = ".dbf"
            resValue("string", "app_name", "HDroidGUI Browse DBF")
        }
        create("sci") {
            dimension = "example"
            applicationId = "br.com.sci.android"
            resValue("string", "app_name", "SCI Android")
        }
        create("rest") {
            dimension = "example"
            applicationIdSuffix = ".rest"
            resValue("string", "app_name", "HDroidGUI Browse HTTPS")
        }
    }
    defaultConfig {
        resValue("string", "app_name", "HDroidGUI")
        applicationId = namespace
        minSdk = 24
        targetSdk = 37
        versionCode = 6
        versionName = "1.0"
    }
}

dependencies {
    implementation(project(":hdroidgui"))
    implementation("androidx.activity:activity:1.10.1")
    implementation("androidx.camera:camera-camera2:1.4.2")
    implementation("androidx.camera:camera-lifecycle:1.4.2")
    implementation("androidx.camera:camera-view:1.4.2")
    implementation("com.google.mlkit:barcode-scanning:17.3.0")
}

abstract class CompileDemo : Exec() {
    @get:OutputDirectory
    abstract val generatedDirectory: DirectoryProperty
}

val native = project(":hdroidgui").layout.buildDirectory.dir("harbour")
androidComponents.onVariants { variant ->
    val example = variant.productFlavors.single { it.first == "example" }.second
    val sourceDir = if (example == "completa") "main" else example
    val source = file("src/$sourceDir/harbour/main.prg")
    val exampleIncludes = listOf(file("src/dbf/harbour"), file("src/rest/harbour"), file("src/main/harbour"))
    val assets = layout.buildDirectory.dir("generated/harbourAssets/${variant.name}")
    val taskName = "compile${variant.name.replaceFirstChar { it.uppercaseChar() }}Harbour"

    val compileDemo = tasks.register<CompileDemo>(taskName) {
        dependsOn(":hdroidgui:buildHarbour")
        inputs.file(rootProject.file("scripts/harbour-revision.txt"))
        inputs.file(source)
        exampleIncludes.forEach { inputs.dir(it) }
        inputs.dir(rootProject.file("src/include"))
        generatedDirectory.set(assets)
        doFirst {
            val revision = rootProject.file("scripts/harbour-revision.txt").readText().trim()
            val host = native.get().dir("host-$revision").asFile
            val executable = host.resolve("bin").walkTopDown().first { it.isFile && it.name == "harbour" }
            val dest = assets.get().asFile.apply { mkdirs() }
            commandLine(listOf(executable, source, "-gh", "-n", "-q",
                "-i${host.resolve("include")}", "-i${rootProject.file("src/include")}",
                "-o${dest.resolve("main.hrb")}") + exampleIncludes.map { "-i$it" })
        }
    }
    variant.sources.assets?.addGeneratedSourceDirectory(compileDemo, CompileDemo::generatedDirectory)
}
