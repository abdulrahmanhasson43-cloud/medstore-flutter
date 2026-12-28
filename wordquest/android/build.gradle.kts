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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

gradle.buildFinished {
    failure?.let { e ->
        var cause: Throwable? = e
        val parts = mutableListOf<String>()
        while (cause != null && parts.size < 8) {
            parts.add(cause.message ?: cause.javaClass.simpleName)
            cause = cause.cause
        }
        println("::error title=WordQuestBuild::" + parts.joinToString(" <- ").replace("\n", " | ").take(900))
    }
}

subprojects {
    tasks.configureEach {
        if (name.startsWith("compileFlutterBuild")) {
            doFirst {
                val wrapper = File(rootProject.projectDir, "../tool/flutter-wrap.sh")
                if (wrapper.exists()) {
                    wrapper.setExecutable(true)
                    try {
                        val setter = javaClass.methods.firstOrNull { it.name == "setFlutterExecutable" }
                        setter?.invoke(this, wrapper)
                    } catch (e: Exception) {
                        println("::warning title=WordQuestWrap::" + (e.message ?: "wrap failed"))
                    }
                }
            }
        }
    }
}
