allprojects {
    repositories {
        google()
        mavenCentral()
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

// Align file_picker 8.3.7 compileSdk with flutter_plugin_android_lifecycle (API 36).
subprojects {
    if (name == "file_picker") {
        plugins.withId("com.android.library") {
            extensions.getByType(
                com.android.build.api.variant.LibraryAndroidComponentsExtension::class.java
            ).finalizeDsl { extension ->
                extension.compileSdk = 36
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
