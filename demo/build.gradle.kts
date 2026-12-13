plugins {
    id("com.android.application")
}

android {
    namespace = "su.harbour.hDroidGUI.demo"
    compileSdk { version = release(37) }
    buildToolsVersion = "37.0.0"
    ndkVersion = "30.0.16248370"
    defaultConfig {
        applicationId = namespace
        minSdk = 24
        targetSdk = 37
        versionCode = 1
        versionName = "1.0"
    }
}

dependencies { implementation(project(":hdroidgui")) }

abstract class CompileDemo : Exec() {
    @get:OutputDirectory
    abstract val generatedDirectory: DirectoryProperty
}

val native = project(":hdroidgui").layout.buildDirectory.dir("harbour")
val assets = layout.buildDirectory.dir("generated/harbourAssets")
val compileDemo by tasks.registering(CompileDemo::class) {
    dependsOn(":hdroidgui:buildHarbour")
    val source = file("src/main/harbour/main.prg")
    inputs.file(source)
    inputs.dir(rootProject.file("src/include"))
    generatedDirectory.set(assets)
    doFirst {
        val host = native.get().dir("host").asFile
        val executable = host.resolve("bin").walkTopDown().first { it.isFile && it.name == "harbour" }
        val dest = assets.get().asFile.apply { mkdirs() }
        commandLine(executable, source, "-gh", "-n", "-q", "-i${host.resolve("include")}",
            "-i${rootProject.file("src/include")}", "-o${dest.resolve("main.hrb")}")
    }
}
androidComponents.onVariants { variant ->
    variant.sources.assets?.addGeneratedSourceDirectory(compileDemo, CompileDemo::generatedDirectory)
}
