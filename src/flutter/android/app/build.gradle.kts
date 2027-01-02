import com.flutter.gradle.tasks.FlutterTask
import groovy.json.JsonSlurper
import java.security.MessageDigest
import java.time.OffsetDateTime
import java.time.ZoneOffset
import java.util.Base64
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

val minnowId = "app.littlefish.android"
val legacyBuild = when (providers.environmentVariable("DSH_LEGACY_BUILD").orNull) {
    null, "", "0" -> false
    "1" -> true
    else -> error("DSH_LEGACY_BUILD must be 0 or 1")
}
val baseApplicationId = if (legacyBuild) "dsh.go.android" else minnowId

// Keep the branch default in gradle.properties so IDE and source archive builds agree.
val runBuild = providers.environmentVariable("DSH_RUN_BUILD").orNull == "1"
val sideBuild = when (providers.environmentVariable("DSH_SIDE_BUILD").orNull) {
    null, "" -> !runBuild && providers.gradleProperty("dsh.defaultSideBuild").orNull == "true"
    "1" -> true
    "0" -> false
    else -> error("DSH_SIDE_BUILD must be 0 or 1")
}
check(!legacyBuild || (!runBuild && !sideBuild)) { "The DSH transition build must use its original package" }
check(!sideBuild || !runBuild) { "Choose only one DSH build track" }
val variantSuffix = when {
    runBuild -> ".run"
    sideBuild -> ".test"
    else -> ""
}
// Choose both identities together. local.properties may still contain the other package's version.
val packageVersion = if (legacyBuild) "1.1.4" else rootProject.file("../pubspec.yaml").readLines()
    .single { it.startsWith("version:") }.substringAfter(':').substringBefore('+').trim()
val track = variantSuffix.removePrefix(".").ifEmpty { "main" }

abstract class VariantResources : DefaultTask() {
    @get:InputFile abstract val sourceShortcuts: RegularFileProperty
    @get:Input abstract val baseId: Property<String>
    @get:Input abstract val targetPackage: Property<String>
    @get:Input abstract val generateRunIconBackground: Property<Boolean>
    @get:OutputDirectory abstract val outputDir: DirectoryProperty

    @TaskAction
    fun write() {
        val main = baseId.get()
        val text = sourceShortcuts.get().asFile.readText()
        check("android:targetPackage=\"$main\"" in text && "android:action=\"$main.action.NEW_CHAT\"" in text) {
            "shortcuts.xml must target $main and its new-chat action"
        }
        val root = outputDir.get().asFile
        val xmlDir = root.resolve("xml")
        xmlDir.mkdirs()
        xmlDir.resolve("shortcuts.xml").writeText(text.replace(main, targetPackage.get()))
        if (generateRunIconBackground.get()) {
            val drawableDir = root.resolve("drawable")
            drawableDir.mkdirs()
            drawableDir.resolve("ic_launcher_background.xml").writeText(
                """
                <?xml version="1.0" encoding="utf-8"?>
                <!-- Minnow Run adaptive launcher background: warm amber-coral gradient to distinguish from Minnow's blue. -->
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
val runtimeOut = runtimeRoot.resolve("out-native")

// Keep the existing UTC+8 build-number scheme for IDE runs using the +1
// placeholder. Otherwise prefer the explicit Flutter build number.
fun buildMinuteVersionCode(): Int {
    val t = OffsetDateTime.now(ZoneOffset.ofHours(8))
    return (t.year - 2026) * 100_000_000 + t.monthValue * 1_000_000 + t.dayOfMonth * 10_000 + t.hour * 100 + t.minute
}

val packageBuild = flutter.versionCode.takeIf { it > 1 } ?: buildMinuteVersionCode()
val fixedDefines = mapOf(
    "DSH_APP_TRACK" to track,
    "DSH_LEGACY_BUILD" to legacyBuild.toString(),
    "FLUTTER_BUILD_NAME" to packageVersion,
    "FLUTTER_BUILD_NUMBER" to packageBuild.toString(),
)
val userDefines = findProperty("dart-defines")?.toString().orEmpty().split(",").filter {
    it.isNotEmpty() && String(Base64.getDecoder().decode(it)).substringBefore('=') !in fixedDefines
}
extra["dart-defines"] = (userDefines + fixedDefines.map { (name, value) ->
    Base64.getEncoder().encodeToString("$name=$value".toByteArray())
}).joinToString(",")

android {
    namespace = "dsh.app"
    sourceSets["main"].java.srcDirs("../../../kotlin")
    sourceSets["test"].java.srcDir("../../../../test/android/java")
    sourceSets["androidTest"].apply {
        java.srcDir("../../../../test/tool/androidTest")
        manifest.srcFile("../../../../test/tool/androidTest/AndroidManifest.xml")
    }
    compileSdk = flutter.compileSdkVersion
    // The device tests use InstrumentationTestCase; these platform libraries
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
        applicationId = baseApplicationId
        buildConfigField("boolean", "LEGACY_BUILD", legacyBuild.toString())
        buildConfigField("String", "BASE_APPLICATION_ID", "\"$baseApplicationId\"")
        testInstrumentationRunner = "android.test.InstrumentationTestRunner"
        // Android's default test APK ID for main would collide with the Dev app.
        if (variantSuffix.isEmpty()) testApplicationId = "$baseApplicationId.instrumentation"
        if (variantSuffix.isNotEmpty()) applicationIdSuffix = variantSuffix
        // The release feed has no APK compatible with the isolated test package.
        buildConfigField("boolean", "SELF_UPDATE_ENABLED", (!sideBuild).toString())
        val label = when {
            legacyBuild -> "@string/legacy_app_name"
            runBuild -> "@string/run_app_name"
            sideBuild -> "@string/test_app_name"
            else -> "@string/app_name"
        }
        manifestPlaceholders["legacyTransferEnabled"] = legacyBuild.toString()
        manifestPlaceholders["appLabel"] = label
        manifestPlaceholders["launcherLabel"] = label
        // Keep the same media directory when the user switches UI languages.
        val albumName = when {
            legacyBuild -> "DSH for Android"
            runBuild -> "Minnow Run"
            sideBuild -> "Minnow Dev"
            else -> "Minnow"
        }
        buildConfigField("String", "ALBUM_NAME", "\"$albumName\"")
        manifestPlaceholders["phoneA11yLabel"] = when {
            legacyBuild -> "@string/legacy_phone_a11y_label"
            sideBuild -> "@string/test_phone_a11y_label"
            else -> "@string/phone_a11y_label"
        }
        minSdk = 26
        targetSdk = 36
        versionCode = packageBuild
        versionName = packageVersion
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
        // The Node executable and its libraries must be available in nativeLibraryDir.
        jniLibs {
            useLegacyPackaging = true
            keepDebugSymbols += listOf(
                "**/libnode.so", "**/libdsh*.so", "**/libc++_shared.so",
                "**/libpython3.14.so", "**/lib*_python.so",
            )
        }
        // The CommonMark parser and its GFM extensions each ship their licence at the same path.
        resources.merges += "META-INF/LICENSE.txt"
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

    androidResources {
        noCompress += "tgz"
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

    // 不打扰模式 (phone/background): a shell-uid privileged display via Shizuku or self-ADB.
    implementation("dev.rikka.shizuku:api:13.1.5")       // MIT
    implementation("dev.rikka.shizuku:provider:13.1.5")  // MIT
    implementation("com.github.MuntashirAkon:libadb-android:3.1.1") // used under its Apache-2.0 option; pulls in spake2-android (LGPL-3.0)
    implementation("org.conscrypt:conscrypt-android:2.8.0")         // Apache-2.0: libadb TLS/pairing
    // MIT: self-signed adb client cert. The same jdk15to18 family libadb-android
    // pulls in (bcprov-jdk15to18:1.81); adding jdk18on next to it duplicates every class.
    implementation("org.bouncycastle:bcpkix-jdk15to18:1.81")
    implementation("androidx.webkit:webkit:1.15.0") // Apache-2.0: web islands' force dark (webview_flutter's own version)
    // Text-only Markdown for the system assistant's native reply preview.
    implementation("io.noties.markwon:core:4.6.2")
    implementation("io.noties.markwon:ext-strikethrough:4.6.2")
    implementation("io.noties.markwon:ext-tables:4.6.2")
    // Apache-2.0: the app's clips (launch/LaunchClipPlugin.kt). Its one-item repeat buffers the
    // next round before the seam, so a video wallpaper loops without a pause; MediaPlayer's didn't.
    implementation("androidx.media3:media3-exoplayer:1.8.0")

}

if (legacyBuild || variantSuffix.isNotEmpty()) {
    val variantResources = tasks.register<VariantResources>("variantResources") {
        sourceShortcuts.set(file("src/main/res/xml/shortcuts.xml"))
        baseId.set(minnowId)
        targetPackage.set(baseApplicationId + variantSuffix)
        generateRunIconBackground.set(runBuild)
        outputDir.set(layout.buildDirectory.dir("generated/$baseApplicationId-$track-res"))
    }
    // Keep the shortcut action and target aligned for both package families.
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
        return (value as Number).toLong().also { check(it in 1..(Long.MAX_VALUE / 230)) { "Invalid runtime size: $key" } }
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
        val version = data.string("runtimeVersion")
        check(version == "native-${data.string("dshVersion")}-${version.takeLast(16)}" &&
            version.takeLast(16).matches(Regex("[0-9a-f]{16}"))) { "Invalid runtimeVersion" }
        check(root.resolve("assets").list()?.toSet() == setOf("runtime") &&
            root.resolve("jniLibs").list()?.toSet() == setOf(target)) { "Unexpected files in the $target runtime" }
        val spec = JsonSlurper().parse(engineSpec.get().asFile) as Map<*, *>
        val engine = JsonSlurper().parse(androidSpec.get().asFile) as Map<*, *>
        check(data.string("dshVersion") == spec.string("dshVersion")) { "Unexpected DSH version" }
        check(data.string("nodeVersion") == engine.string("nodeVersion")) { "Unexpected Node version" }
        val patches = data["dshPatches"] as? List<*> ?: error("Missing Android patches in $manifest")
        for (patch in engine["requiredPatches"] as List<*>) {
            check(patch in patches) { "Missing Android patch $patch in $manifest" }
        }
        check(data["schema"] == 3 && data.keys.none { it in setOf("launch", "rootfs", "rootfsFormat", "rootfsSha256", "upgrade", "directEngine", "baseCompatibility") }) {
            "Expected an Android Node runtime (schema 3)"
        }
        val layers = data.section("layers")
        val names = setOf("deps", "dsh")
        check(layers.keys == names && assets.list()?.toSet() == names.map { "$it.tgz" }.toSet() + "manifest.json")
        for (name in names) {
            val info = layers.section(name)
            val size = info.size("uncompressedBytes")
            check(info.string("asset") == "$name.tgz" && size > 0)
            if ("installBytes" in info) check(info.size("installBytes") >= size)
            verify(assets.resolve("$name.tgz"), info.size("bytes"), info.string("sha256"))
        }
        val extensions = engine["pythonExtensions"] as List<*>
        val libs = setOf(
            "libnode.so", "libc++_shared.so", "libdshnode.so", "libdshfs.so", "libdshpty.so",
            "libdshbash.so", "libdshcmd.so", "libdshgit.so", "libdshgitremote.so", "libdshpython.so",
            "libpython3.14.so", "libcrypto_python.so", "libssl_python.so", "libsqlite3_python.so",
        ) + extensions.map { "libdshpy_$it.so" }
        val dir = root.resolve("jniLibs/$target")
        check(dir.list()?.toSet() == libs && data.section("jniLibs").keys == libs)
        for (name in libs) {
            val info = data.section("jniLibs").section(name)
            val file = dir.resolve(name)
            verify(file, info.size("bytes"), info.string("sha256"))
            val header = file.inputStream().use { it.readNBytes(20) }
            val machine = if (target == "arm64-v8a") 183 else 62
            // ELF64 little-endian and e_machine for the selected Android ABI.
            check(header.size == 20 && header.copyOf(6).contentEquals(byteArrayOf(127, 69, 76, 70, 2, 1)) &&
                header[18] == machine.toByte() && header[19] == 0.toByte()) { "Wrong native architecture: $file" }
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
