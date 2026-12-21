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
    // Some plugins (e.g. onnxruntime 1.4.1) still pin an old compileSdk that is
    // lower than what current AndroidX dependencies require; align them with 36.
    afterEvaluate {
        val androidExtension = project.extensions.findByName("android") ?: return@afterEvaluate
        val methods = androidExtension.javaClass.methods
        for (name in listOf("setCompileSdk", "setCompileSdkVersion")) {
            val method = methods.firstOrNull {
                it.name == name && it.parameterCount == 1
            } ?: continue
            try {
                method.invoke(androidExtension, 36)
            } catch (_: Throwable) {
                // Extension uses a different DSL type; ignore.
            }
        }
    }
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
