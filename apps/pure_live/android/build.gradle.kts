import java.io.File

allprojects {
    repositories {
        google()
        mavenCentral()
        // The flv_lzc fork's 16 KB-page fplayer-core rebuild ships as a
        // repository-local Maven layout inside the pub checkout's own
        // `android/libs` (its module repositories do not reach :app's
        // transitive resolution, so every project needs the path itself).
        maven {
            val pubGit = File(System.getProperty("user.home"), "AppData/Local/Pub/Cache/git")
            val checkout = pubGit.listFiles()
                ?.filter { it.name.startsWith("flv_lzc-") }
                ?.map { File(it, "android/libs") }
                ?.firstOrNull { File(it, "io/github/flutterplayer/fplayer-core").isDirectory }
            url = uri(checkout?.toURI() ?: pubGit.toURI())
            content { includeModule("io.github.flutterplayer", "fplayer-core") }
        }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
