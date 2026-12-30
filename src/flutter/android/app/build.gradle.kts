import com.flutter.gradle.tasks.FlutterTask
import groovy.json.JsonSlurper
import java.security.MessageDigest
import java.time.OffsetDateTime
import java.time.ZoneOffset
import java.util.HexFormat
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Flutter assembles Dart bindings from merged catalogs; prepare them on direct
// Gradle builds too, including clean + assemble with an existing Pub setup.
val prepareFlutterLocalizations = tasks.register<Exec>("prepareFlutterLocalizations") {
    workingDir("../..")
    commandLine("python3", "tool/l10n_merge.py", "--no-gen")
    mustRunAfter(rootProject.tasks.named("clean"))
}
tasks.withType<FlutterTask>().configureEach {
    dependsOn(prepareFlutterLocalizations)
}

val keyProps = Properties().apply {
    rootProject.file("key.properties").takeIf { it.exists() }?.inputStream()?.use { load(it) }
}

// A password may be nothing but spaces; a path or an alias may not.
val hasWholeReleaseKey = listOf("storeFile", "keyAlias").all { !keyProps.getProperty(it).isNullOrBlank() } &&
    listOf("storePassword", "keyPassword").all { !keyProps.getProperty(it).isNullOrEmpty() } &&
    file(keyProps.getProperty("storeFile")).isFile

// Side-by-side builds:
// - `--side` (DSH_SIDE_BUILD=1): local dev/test build (.test, "DSH Go 测试").
// - `--run`  (DSH_RUN_BUILD=1): public preview track (.run, "DSH Run", own icon tint & update feed).
// Separate application IDs let test builds coexist with a signed installation.
val sideBuild = providers.environmentVariable("DSH_SIDE_BUILD").orNull == "1"
val runBuild = providers.environmentVariable("DSH_RUN_BUILD").orNull == "1"
val nativeEngine = providers.environmentVariable("DSH_NATIVE_ENGINE").orNull == "1"
check(listOf(sideBuild, runBuild, nativeEngine).count { it } <= 1) { "Choose only one DSH build track" }
val variantSuffix = when {
    nativeEngine -> ".node"
    runBuild -> ".run"
    sideBuild -> ".test"
    else -> ""
}
// Static shortcuts name their target package literally; side/run
// resources get a copy naming their own, and run builds also get a distinct
// warm amber adaptive-icon background (registered further down).
abstract class VariantResources : DefaultTask() {
    @get:InputFile abstract val sourceShortcuts: RegularFileProperty
    @get:Input abstract val suffix: Property<String>
    @get:Input abstract val generateRunIconBackground: Property<Boolean>
    @get:OutputDirectory abstract val outputDir: DirectoryProperty

    @TaskAction
    fun write() {
        val main = "android:targetPackage=\"dsh.go.android\""
        val text = sourceShortcuts.get().asFile.readText()
        check(main in text) { "shortcuts.xml no longer names the package as $main" }
        val root = outputDir.get().asFile
        val xmlDir = root.resolve("xml")
        xmlDir.mkdirs()
        xmlDir.resolve("shortcuts.xml").writeText(
            text.replace(main, "android:targetPackage=\"dsh.go.android${suffix.get()}\""))
        if (generateRunIconBackground.get()) {
            val drawableDir = root.resolve("drawable")
            drawableDir.mkdirs()
            drawableDir.resolve("ic_launcher_background.xml").writeText(
                """
                <?xml version="1.0" encoding="utf-8"?>
                <!-- DSH Run adaptive launcher background: warm amber-coral gradient to distinguish from DSH Go's blue. -->
                <vector xmlns:android="http://schemas.android.com/apk/res/android"
                    xmlns:aapt="http://schemas.android.com/aapt"
                    android:width="108dp"
                    android:height="108dp"
                    android:viewportWidth="108"
                    android:viewportHeight="108">
                    <path android:pathData="M0,0h108v108h-108z">
                        <aapt:attr name="android:fillColor">
                            <gradient
                                android:type="linear"
                                android:startX="7.57"
                                android:startY="-5.87"
                                android:endX="100.43"
                                android:endY="113.87">
                                <item android:offset="0" android:color="#FFF5A26B" />
                                <item android:offset="1" android:color="#FFD94E28" />
                            </gradient>
                        </aapt:attr>
                    </path>
                </vector>
                """.trimIndent() + "\n"
            )
        }
    }
}

// Per-ABI runtime bundles are supplied separately; see README.
val runtimeRoot = rootProject.file("../../../runtime")
val runtimeOut = runtimeRoot.resolve(if (nativeEngine) "out-native" else "out")
// libtawcroot.so for the opt-in tawcroot launch method (runtime/tawcroot/build.py; missing = unavailable).
val tawcrootOut = rootProject.file("../../../runtime/out-tawcroot")

// Keep the existing UTC+8 build-number scheme for IDE runs using the +1
// placeholder. Otherwise prefer the explicit Flutter build number.
fun buildMinuteVersionCode(): Int {
    val t = OffsetDateTime.now(ZoneOffset.ofHours(8))
    return (t.year - 2026) * 100_000_000 + t.monthValue * 1_000_000 + t.dayOfMonth * 10_000 + t.hour * 100 + t.minute
}

android {
    namespace = "dsh.app"
    sourceSets["main"].java.srcDirs("../../../kotlin")
    sourceSets["test"].java.srcDir("../../../../test/android/java")
    compileSdk = flutter.compileSdkVersion
    // The device tests under src/androidTest are AndroidTestCase tests; these platform libraries
    // carry that API (no longer in android.jar). Device-test classpath only.
    useLibrary("android.test.base")
    useLibrary("android.test.runner")
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        buildConfig = true
    }

    defaultConfig {
        applicationId = "dsh.go.android"
        buildConfigField("boolean", "NATIVE_ENGINE", nativeEngine.toString())
        if (variantSuffix.isNotEmpty()) applicationIdSuffix = variantSuffix
        manifestPlaceholders["appLabel"] = when {
            nativeEngine -> "DSH Go 原生"
            runBuild -> "DSH Run"
            sideBuild -> "DSH Go 测试"
            else -> "DSH Go"
        }
        // java.nio.file (symlinks while unpacking the rootfs) needs API 26.
        minSdk = 26
        // Target 28 like Termux, so the API 29+ exec restriction on app-private
        // files does not apply to binaries inside the rootfs.
        targetSdk = 28
        versionCode = flutter.versionCode.takeIf { it > 1 } ?: buildMinuteVersionCode()
        // The updater compares the downloaded APK's own name to its release tag.
        versionName = flutter.versionName
    }

    flavorDimensions += "abi"
    productFlavors {
        create("arm64") {
            dimension = "abi"
            ndk { abiFilters += "arm64-v8a" }
        }
        create("x64") {
            dimension = "abi"
            ndk { abiFilters += "x86_64" }
        }
    }

    sourceSets {
        getByName("main") {
            if (!nativeEngine) jniLibs.srcDir(File(tawcrootOut, "jniLibs"))
        }
        getByName("arm64") {
            assets.srcDir(File(runtimeOut, "arm64-v8a/assets"))
            jniLibs.srcDir(File(runtimeOut, "arm64-v8a/jniLibs"))
        }
        getByName("x64") {
            assets.srcDir(File(runtimeOut, "x86_64/assets"))
            jniLibs.srcDir(File(runtimeOut, "x86_64/jniLibs"))
        }
    }

    packaging {
        // proot and friends ship as lib*.so; they must be extracted to
        // nativeLibraryDir so they can be executed.
        jniLibs {
            useLegacyPackaging = true
            // Keep the Termux binaries byte-identical to runtime/out (their hashes are in the manifest).
            if (nativeEngine) keepDebugSymbols += listOf(
                "**/libnode.so", "**/libdshnode.so", "**/libdshfs.so", "**/libc++_shared.so",
            )
            else keepDebugSymbols += listOf("**/libproot.so", "**/libproot-loader.so", "**/libtalloc.so", "**/libandroid-shmem.so", "**/libtawcroot.so")
        }
        // BouncyCastle's Picnic signature tables (1.2 MB compressed): nothing here registers the PQC provider.
        resources.excludes += listOf(
            "org/bouncycastle/pqc/crypto/picnic/lowmcL1.bin.properties",
            "org/bouncycastle/pqc/crypto/picnic/lowmcL3.bin.properties",
            "org/bouncycastle/pqc/crypto/picnic/lowmcL5.bin.properties",
            "DebugProbesKt.bin",
            "META-INF/*.version",
            "kotlin-tooling-metadata.json",
        )
    }

    lint {
        // targetSdk 28 is deliberate (see docs/architecture.md); not a Play build.
        disable += "ExpiredTargetSdkVersion"
    }

    androidResources {
        noCompress += listOf("gz", "xz", "zst", "tar", "tgz")
    }

    signingConfigs {
        if (hasWholeReleaseKey) {
            create("release") {
                storeFile = keyProps.getProperty("storeFile")?.let { file(it) }
                storePassword = keyProps.getProperty("storePassword")
                keyAlias = keyProps.getProperty("keyAlias")
                keyPassword = keyProps.getProperty("keyPassword")
                // All three schemes: AGP drops v1 for minSdk 24+, but some installers and
                // security scanners on Chinese ROMs still read the JAR signature.
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
            }
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            signingConfig = signingConfigs.findByName("release")
            // Ours on top of Flutter's: phone control's privileged process and
            // its TLS libraries are reached by class name (see the file).
            proguardFiles("proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

// Local JVM tests need the desktop JNI library, not Android's classes.jar.
configurations.matching { it.name.endsWith("UnitTestRuntimeClasspath") }.configureEach {
    exclude(group = "com.microsoft.onnxruntime", module = "onnxruntime-android")
}

dependencies {
    // MIT. The optional sound-activity detector loads ONNX Runtime via JNI.
    // 1.23.2 crashed on Snapdragon 8 Elite with Android 16 (SME, onnxruntime#27884).
    implementation("com.microsoft.onnxruntime:onnxruntime-android:1.27.0")
    testImplementation("com.microsoft.onnxruntime:onnxruntime:1.27.0")
    // Bundled Chinese OCR. SDK statistics disclosed separately; initialization is opt-in per use.
    implementation("com.google.mlkit:text-recognition-chinese:16.0.1")
    testImplementation("junit:junit:4.13.2")
    // Android stubs do not implement JSONObject in local JVM upgrade tests.
    testImplementation("org.json:json:20240303")

    // .tar.xz support for the rootfs bundle.
    implementation("org.tukaani:xz:1.10")

    // 不打扰模式 (phone/background): a shell-uid privileged display via Shizuku or self-ADB.
    implementation("dev.rikka.shizuku:api:13.1.5")       // MIT
    implementation("dev.rikka.shizuku:provider:13.1.5")  // MIT
    implementation("com.github.MuntashirAkon:libadb-android:3.1.1") // used under its Apache-2.0 option; pulls in spake2-android (LGPL-3.0)
    implementation("org.conscrypt:conscrypt-android:2.8.0")         // Apache-2.0: libadb TLS/pairing
    // MIT: self-signed adb client cert. The same jdk15to18 family libadb-android
    // pulls in (bcprov-jdk15to18:1.81); adding jdk18on next to it duplicates every class.
    implementation("org.bouncycastle:bcpkix-jdk15to18:1.81")
    implementation("androidx.webkit:webkit:1.15.0") // Apache-2.0: web islands' force dark (webview_flutter's own version)
    // Apache-2.0: the app's clips (launch/LaunchClipPlugin.kt). Its one-item repeat buffers the
    // next round before the seam, so a video wallpaper loops without a pause; MediaPlayer's didn't.
    implementation("androidx.media3:media3-exoplayer:1.8.0")

}

if (variantSuffix.isNotEmpty()) {
    val variantResources = tasks.register<VariantResources>("variantResources") {
        sourceShortcuts.set(file("src/main/res/xml/shortcuts.xml"))
        suffix.set(variantSuffix)
        generateRunIconBackground.set(runBuild)
        outputDir.set(layout.buildDirectory.dir(if (runBuild) "generated/run-res" else "generated/side-res"))
    }
    // Generated resources sit above main's for every side/run variant.
    androidComponents.onVariants(androidComponents.selector().all()) { variant ->
        variant.sources.res?.addGeneratedSourceDirectory(variantResources, VariantResources::outputDir)
    }
}

// Never silently produce an unsigned or debug-signed release. Compiling
// sources and verifying just a runtime remain possible without private keys.
val verifyReleaseSigning = tasks.register("verifyReleaseSigning") {
    group = "verification"
    inputs.property("configured", hasWholeReleaseKey)
    doLast {
        check(inputs.properties["configured"] == true) {
            "Release signing requires src/flutter/android/key.properties with storeFile, storePassword, " +
                "keyAlias and keyPassword plus an existing keystore. See README."
        }
    }
}

// Match RuntimeManifest and the installer's digest check before merging assets.
abstract class VerifyRuntimeBundle : DefaultTask() {
    @get:Input abstract val abi: Property<String>
    @get:Input abstract val native: Property<Boolean>
    @get:InputFile @get:PathSensitive(PathSensitivity.NONE)
    abstract val androidSpec: RegularFileProperty
    @get:InputFiles @get:PathSensitive(PathSensitivity.RELATIVE)
    abstract val bundle: DirectoryProperty
    @get:InputFile @get:PathSensitive(PathSensitivity.NONE)
    abstract val engineSpec: RegularFileProperty

    private fun Map<*, *>.section(key: String) = this[key] as? Map<*, *> ?: error("Missing runtime object: $key")
    private fun Map<*, *>.string(key: String) =
        (this[key] as? String)?.takeIf { it.isNotBlank() } ?: error("Missing runtime field: $key")
    private fun Map<*, *>.size(key: String): Long {
        val value = this[key]
        check(value is Int || value is Long) { "Missing or invalid runtime size: $key" }
        return (value as Number).toLong().also { check(it >= 0) { "Negative runtime size: $key" } }
    }
    private val sha256 = Regex("[a-f0-9]{64}")

    private fun verify(file: File, bytes: Long, hash: String) {
        check(file.isFile && bytes > 0 && file.length() == bytes) { "Missing runtime file or size mismatch: $file" }
        check(hash.matches(sha256)) { "Invalid SHA-256 for $file" }
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                digest.update(buffer, 0, n)
            }
        }
        check(HexFormat.of().formatHex(digest.digest()) == hash) { "Runtime SHA-256 mismatch: $file" }
    }

    @TaskAction
    fun verifyBundle() {
        val root = bundle.get().asFile
        val target = abi.get()
        val assets = root.resolve("assets/runtime")
        val manifest = assets.resolve("manifest.json")
        check(manifest.isFile) { "Missing runtime manifest. Supply the $target runtime bundle at $root (see README)." }
        val data = JsonSlurper().parse(manifest) as? Map<*, *> ?: error("Invalid manifest: $manifest")
        check(data["abi"] == target) { "Expected $target in $manifest" }
        check(data.string("runtimeVersion").matches(Regex("[A-Za-z0-9._-]+"))) { "Invalid runtimeVersion" }
        val spec = JsonSlurper().parse(engineSpec.get().asFile) as Map<*, *>
        val engine = if (native.get()) JsonSlurper().parse(androidSpec.get().asFile) as Map<*, *> else spec
        check(data.string("dshVersion") == spec.string("dshVersion")) { "Unexpected DSH version" }
        check(data.string("nodeVersion") == engine.string("nodeVersion")) { "Unexpected Node version" }
        val patches = data["dshPatches"] as? List<*> ?: error("Missing Android patches in $manifest")
        for (patch in engine["requiredPatches"] as List<*>) {
            check(patch in patches) { "Missing Android patch $patch in $manifest" }
        }
        if (native.get()) {
            check(data["schema"] == 3 && "launch" !in data && "rootfs" !in data)
            val layers = data.section("layers")
            val names = setOf("deps", "dsh")
            check(layers.keys == names && assets.list()?.toSet() == names.map { "$it.tgz" }.toSet() + "manifest.json")
            for (name in names) {
                val info = layers.section(name)
                check(info.string("asset") == "$name.tgz" && info.size("uncompressedBytes") > 0)
                verify(assets.resolve("$name.tgz"), info.size("bytes"), info.string("sha256"))
            }
            val libs = setOf("libnode.so", "libc++_shared.so", "libdshnode.so", "libdshfs.so")
            val dir = root.resolve("jniLibs/$target")
            check(dir.list()?.toSet() == libs && data.section("jniLibs").keys == libs)
            for (name in libs) {
                val info = data.section("jniLibs").section(name)
                verify(dir.resolve(name), info.size("bytes"), info.string("sha256"))
            }
            return
        }
        val launch = data.section("launch")
        val argv = launch["argv"] as? List<*>
        check(!argv.isNullOrEmpty() && argv.all { it is String }) { "Missing or invalid runtime launch.argv" }
        if ("env" in launch) check(launch.section("env").values.all { it is String }) { "Invalid launch.env" }
        val schema = if ("schema" in data) data["schema"] else 1
        if (schema == 2 || "upgrade" in data) verifyUpgrade(data.section("upgrade"))
        when (schema) {
            1 -> {
                check("layers" !in data) { "Unexpected layers in a schema 1 runtime" }
                val name = data.string("rootfs")
                check(name == File(name).name && listOf(".tar.xz", ".tar.gz", ".tgz", ".tar").any(name::endsWith)) {
                    "Invalid rootfs archive: $name"
                }
                verify(assets.resolve(name), data.size("rootfsBytes"), data.string("rootfsSha256").lowercase())
            }
            2 -> {
                check(listOf("rootfs", "rootfsSha256", "rootfsFormat").none { it in data }) {
                    "Unexpected legacy rootfs fields in a layered runtime"
                }
                val base = data.section("baseCompatibility")
                val os = base.section("osRelease")
                check(base["schema"] == 1 && "python3Sha256" in base &&
                    (base["python3Sha256"] == null || base.string("python3Sha256").matches(sha256)) &&
                    os.string("ID").isNotBlank() && os.string("VERSION_ID").isNotBlank()) { "Invalid baseCompatibility" }
                val layers = data.section("layers")
                for (part in listOf("base", "engine")) {
                    val layer = layers.section(part)
                    val name = layer.string("asset")
                    check(name in listOf("$part-$target.tar.xz", "$part-$target.tar.gz") &&
                        layer.string("tarSha256").matches(sha256)) { "Invalid $part layer metadata in $manifest" }
                    layer.size("tarBytes")
                    layer.size("uncompressedBytes")
                    verify(assets.resolve(name), layer.size("bytes"), layer.string("sha256"))
                }
            }
            else -> error("Unsupported runtime schema in $manifest")
        }
        for (name in listOf("libproot.so", "libproot-loader.so", "libtalloc.so", "libandroid-shmem.so")) {
            val lib = root.resolve("jniLibs/$target/$name")
            if ("jniLibs" in data) {
                val entry = data.section("jniLibs").section(name)
                verify(lib, entry.size("bytes"), entry.string("sha256"))
            } else {
                check(lib.isFile && lib.length() > 0) { "Missing $lib" }
            }
        }
    }

    private fun verifyUpgrade(upgrade: Map<*, *>) {
        // EngineUpgradeSpec rejects even a different ordering of these paths.
        val enginePaths = listOf(
            "opt/dsh", "opt/node", "opt/dsh-go", "etc/dsh-app",
            "etc/profile.d/dsh-app.sh", "usr/local/lib/node_modules/pnpm",
            "usr/local/bin/dsh", "usr/local/bin/node", "usr/local/bin/npm", "usr/local/bin/npx",
            "usr/local/bin/corepack", "usr/local/bin/pnpm", "usr/local/bin/pnpx", "usr/local/bin/pn", "usr/local/bin/pnx",
        )
        check(upgrade["schema"] == 1 && upgrade.string("baseId").matches(sha256) &&
            upgrade.string("ubuntuVersion").isNotBlank() && upgrade["paths"] == enginePaths) {
            "Invalid runtime upgrade metadata or unexpected engine paths"
        }
    }
}

androidComponents.onVariants(androidComponents.selector().all()) { variant ->
    val flavor = variant.productFlavors.single { it.first == "abi" }.second
    val targetAbi = when (flavor) {
        "arm64" -> "arm64-v8a"
        "x64" -> "x86_64"
        else -> error("Unknown ABI flavor: $flavor")
    }
    val suffix = variant.name.replaceFirstChar { it.uppercaseChar() }
    val verify = tasks.register<VerifyRuntimeBundle>("verify${suffix}Runtime") {
        group = "verification"
        abi.set(targetAbi)
        bundle.set(runtimeOut.resolve(targetAbi))
        native.set(nativeEngine)
        androidSpec.set(runtimeRoot.resolve("native/engine.json"))
        engineSpec.set(runtimeRoot.resolve("engine.json"))
    }
    val release = variant.buildType == "release"
    tasks.matching { it.name == "merge${suffix}Assets" }.configureEach {
        dependsOn(verify)
        if (release) dependsOn(verifyReleaseSigning)
    }
}

// Test classes share no files or ports, and each fork is its own JVM. Half the cores:
// a fork per core starved the timing-sensitive concurrency tests on a 4-core runner.
tasks.withType<Test>().configureEach {
    maxParallelForks = (Runtime.getRuntime().availableProcessors() / 2).coerceAtLeast(1)
}
