allprojects {
    repositories {
        if (System.getenv("DSH_MAVEN_MIRRORS") != "0") {
            maven { url = uri("https://maven.aliyun.com/repository/google") }
            maven { url = uri("https://maven.aliyun.com/repository/central") }
        }
        google()
        mavenCentral()
        // libadb-android (不打扰模式 self-ADB path) is published on JitPack only.
        maven { url = uri("https://jitpack.io") }
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    // The prebuilt speech libraries still request AGP 7.3. Use the app's Gradle 9 toolchain.
    if (name.startsWith("sherpa_onnx_android_")) {
        buildscript.configurations.named("classpath") {
            exclude(group = "com.android.tools.build", module = "gradle")
        }
        pluginManager.withPlugin("com.android.library") {
            // Keep the existing Android JNI runtime for local media and dictation.
            extensions.configure<com.android.build.api.dsl.LibraryExtension> {
                packaging.jniLibs.excludes += "**/libonnxruntime.so"
                packaging.jniLibs.excludes += "**/libsherpa-onnx-cxx-api.so"
            }
        }
    }
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
