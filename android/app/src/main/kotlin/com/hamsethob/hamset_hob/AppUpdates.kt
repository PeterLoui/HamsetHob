package com.hamsethob.hamset_hob

import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.DownloadManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInstaller
import android.media.AudioManager
import java.security.MessageDigest
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.widget.Toast
import org.json.JSONArray
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

/**
 * التحديث من إصدارات GitHub.
 *
 * - الفحص والإشعار: بنفحص كل ساعة تقريباً (منبّه بيجدد نفسه ويشتغل حتى في وضع السكون، وبيتجدد بعد إعادة التشغيل)،
 *   ولو فيه نسخة أحدث من المركّبة بنعمل إشعار واحد لكل نسخة. الإعدادات (شغّال ولا لأ، وهل النسخ التجريبية) بتجي من التطبيق.
 * - التحديث التلقائي في الخلفية: لما الفحص (كل ساعة) يلاقي نسخة أحدث بنزّلها بـ DownloadManager (واي فاي بس لو مفعّل)،
 *   ونطابق الحجم والبصمة، وبنسلّمها لـ PackageInstaller وقت ما التطبيق يكون في الخلفية ومفيش صوت شغال.
 *   لو أندرويد طلب موافقة بنعمل إشعار «التحديث جاهز، اضغط للتثبيت». التركيب من غير موافقة بيتوقف على النظام (أندرويد ١٢+).
 * - التركيب اليدوي: التطبيق بينزّل الـ APK، وهنا بنسلّمه لـ PackageInstaller. أندرويد بيطلب موافقة المستخدم،
 *   وبيرفض أي نسخة مش متوقّعة بنفس مفتاح التوقيع، فمفيش تركيب لنسخة غريبة.
 */
object AppUpdates {
    private const val PREFS = "hamset_update"
    private const val REPO = "PeterLoui/HamsetHob"
    private const val CHANNEL = "updates_v2"
    private const val NOTIFICATION_ID = 30
    private const val CHECK_EVERY_MS = 50L * 60 * 1000
    const val EXTRA_UPDATE = "open_update"
    const val INSTALL_ACTION = "com.hamsethob.hamset_hob.INSTALL_RESULT"

    private val TAG = Regex("""^v?\d+(?:\.\d+)*\.(\d+)$""")

    /** رقم بناء النسخة المركّبة (versionCode)، وهو رقم التشغيل في GitHub. */
    fun installedBuild(ctx: Context): Long {
        val info = ctx.packageManager.getPackageInfo(ctx.packageName, 0)
        return if (Build.VERSION.SDK_INT >= 28) info.longVersionCode else @Suppress("DEPRECATION") info.versionCode.toLong()
    }

    fun setOptions(ctx: Context, enabled: Boolean, beta: Boolean, auto: Boolean = true, wifiOnly: Boolean = true) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
            .putBoolean("enabled", enabled).putBoolean("beta", beta)
            .putBoolean("auto", auto).putBoolean("wifi_only", wifiOnly).apply()
    }

    /**
     * فيه جلسة تركيب مستنية موافقتك دلوقتي؟ (آخر ١٠ دقايق). لو أيوه، ما نفتحش جلسة تانية للنسخة نفسها:
     * جلسة تانية بتخلّي شاشة الموافقة الأولى تختفي، وده كان بيحصل لما التطبيق يروح للخلفية وانت بتضغط «تحديث».
     */
    fun pendingActive(ctx: Context): Boolean {
        val t = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getLong("pending_since", 0)
        return t > 0 && System.currentTimeMillis() - t < 10L * 60 * 1000
    }

    fun setPending(ctx: Context, on: Boolean) {
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putLong("pending_since", if (on) System.currentTimeMillis() else 0).apply()
    }

    /** آخر نتيجة تركيب، بتظهر في الإعدادات عشان نعرف سبب أي فشل. */
    fun recordStatus(ctx: Context, text: String) {
        val t = java.text.SimpleDateFormat("d/M HH:mm", java.util.Locale.US).format(java.util.Date())
        ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("last_install", "$t · $text").apply()
    }

    fun lastStatus(ctx: Context): String = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("last_install", "") ?: ""

    /** التطبيق قدّام المستخدم (مش هنركّب فوقه وهو شغال). */
    @Volatile var foreground = false

    fun canInstall(ctx: Context) = ctx.packageManager.canRequestPackageInstalls()

    fun openInstallSettings(ctx: Context) {
        try {
            ctx.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${ctx.packageName}")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: Exception) {
        }
    }

    // ─── الفحص والإشعار ───

    /** منبّه كل ساعة تقريباً (setAndAllowWhileIdle: بيشتغل حتى في وضع السكون ومن غير إذن منبّهات دقيقة)، بيجدد نفسه. */
    fun schedule(ctx: Context) {
        val am = ctx.getSystemService(android.app.AlarmManager::class.java)
        val pi = PendingIntent.getBroadcast(
            ctx, 32, Intent(ctx, UpdateCheckReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        try {
            am.setAndAllowWhileIdle(android.app.AlarmManager.RTC_WAKEUP, System.currentTimeMillis() + 60L * 60 * 1000, pi)
        } catch (_: Exception) {
        }
    }

    /** من خيط خلفي. مرة كل ١٢ ساعة، وإشعار واحد لكل نسخة. */
    fun maybeNotify(ctx: Context) {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (!p.getBoolean("enabled", true)) return
        val now = System.currentTimeMillis()
        if (now - p.getLong("last_check", 0) < CHECK_EVERY_MS) return
        p.edit().putLong("last_check", now).apply()

        val releases = try { fetchReleases() } catch (_: Exception) { return }
        val beta = p.getBoolean("beta", true)
        var best = 0L
        var bestName = ""
        var url = ""
        var size = 0L
        var sha: String? = null
        for (i in 0 until releases.length()) {
            val r = releases.optJSONObject(i) ?: continue
            if (r.optBoolean("draft") || (r.optBoolean("prerelease") && !beta)) continue
            val tag = r.optString("tag_name")
            val build = TAG.find(tag)?.groupValues?.get(1)?.toLongOrNull() ?: continue
            if (build <= best) continue
            val assets = r.optJSONArray("assets") ?: continue
            var apk: org.json.JSONObject? = null
            for (k in 0 until assets.length()) {
                val a = assets.optJSONObject(k) ?: continue
                if (a.optString("name").lowercase().endsWith(".apk")) { apk = a; break }
            }
            val u = apk?.optString("browser_download_url") ?: ""
            if (apk == null || !u.startsWith("https://")) continue
            best = build
            bestName = tag.removePrefix("v")
            url = u
            size = apk.optLong("size")
            val d = apk.optString("digest")
            sha = if (d.startsWith("sha256:")) d.substring(7).lowercase() else null
        }
        if (best <= installedBuild(ctx)) return
        // تحديث تلقائي في الخلفية: ننزّل ونركّب بدل الإشعار (لو إذن التركيب متاح)
        if (p.getBoolean("auto", true) && canInstall(ctx) && startDownload(ctx, best, bestName, url, size, sha)) return
        if (p.getLong("notified", 0) >= best) return
        p.edit().putLong("notified", best).apply()
        notifyAvailable(ctx, bestName)
    }

    private fun fetchReleases(): JSONArray {
        val conn = URL("https://api.github.com/repos/$REPO/releases?per_page=15").openConnection() as HttpURLConnection
        conn.connectTimeout = 5_000
        conn.readTimeout = 8_000
        conn.setRequestProperty("Accept", "application/vnd.github+json")
        conn.setRequestProperty("User-Agent", "HamsetHob-Android")
        return try {
            JSONArray(conn.inputStream.bufferedReader().use { it.readText() })
        } finally {
            conn.disconnect()
        }
    }

    private fun notifyAvailable(ctx: Context, version: String) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 33 && !nm.areNotificationsEnabled()) return
        nm.createNotificationChannel(NotificationChannel(CHANNEL, "تحديثات التطبيق", NotificationManager.IMPORTANCE_HIGH))
        val open = PendingIntent.getActivity(
            ctx, 31,
            Intent(ctx, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                putExtra(EXTRA_UPDATE, true)
            },
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val n = Notification.Builder(ctx, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_cross)
            .setContentTitle("نسخة جديدة من همسة حب")
            .setContentText("النسخة $version متاحة، اضغط للتحديث")
            .setStyle(Notification.BigTextStyle().bigText("النسخة $version متاحة. اضغط لفتح التطبيق واختيار «تحديث الآن»."))
            .addAction(Notification.Action.Builder(android.graphics.drawable.Icon.createWithResource(ctx, R.drawable.ic_stat_cross), "تحديث الآن", open).build())
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        try {
            nm.notify(NOTIFICATION_ID, n)
        } catch (_: SecurityException) {
        }
    }

    // ─── التنزيل والتركيب في الخلفية ───

    private fun updatesDir(ctx: Context): File = (ctx.getExternalFilesDir("updates") ?: File(ctx.cacheDir, "updates")).also { it.mkdirs() }

    /** بيرجّع true لو فيه تنزيل شغال أو جاهز للنسخة دي (يعني مايحتاجش إشعار)، false لو مقدرناش نبدأ. */
    private fun startDownload(ctx: Context, build: Long, name: String, url: String, size: Long, sha: String?, explicit: Boolean = false): Boolean {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val dm = ctx.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        // جاهز؟
        val ready = p.getString("ready_path", null)
        if (p.getLong("ready_build", 0) == build && ready != null && File(ready).exists()) {
            installReady(ctx)
            return true
        }
        // شغال أو واقف مستني واي فاي؟
        if (p.getLong("dl_build", 0) == build) {
            val id = p.getLong("dl_id", -1)
            dm.query(DownloadManager.Query().setFilterById(id)).use { c ->
                if (c.moveToFirst()) {
                    val st = c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                    if (st == DownloadManager.STATUS_RUNNING || st == DownloadManager.STATUS_PENDING || st == DownloadManager.STATUS_PAUSED) return true
                }
            }
            // فشل: بنجرّب تاني بحد أقصى ٣ مرات للنسخة
            if (p.getInt("dl_fails", 0) >= 3) return false
        }
        return try {
            updatesDir(ctx).listFiles()?.forEach { it.delete() }
            val file = "hamset-update-$build.apk"
            val req = DownloadManager.Request(Uri.parse(url))
                .setTitle("تحديث همسة حب $name")
                .setDescription("تنزيل النسخة الجديدة")
                .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE)
                .setDestinationInExternalFilesDir(ctx, "updates", file)
                .setAllowedOverRoaming(false)
                .setAllowedNetworkTypes(
                    if (!explicit && p.getBoolean("wifi_only", true)) DownloadManager.Request.NETWORK_WIFI
                    else DownloadManager.Request.NETWORK_WIFI or DownloadManager.Request.NETWORK_MOBILE,
                )
            val id = dm.enqueue(req)
            p.edit().putLong("dl_id", id).putLong("dl_build", build).putLong("dl_size", size)
                .putString("dl_sha", sha).putString("dl_name", name).putString("dl_path", File(updatesDir(ctx), file).absolutePath)
                .putInt("dl_fails", if (p.getLong("dl_build", 0) == build) p.getInt("dl_fails", 0) else 0).apply()
            true
        } catch (_: Exception) {
            false
        }
    }

    /** التنزيل خلص (من الريسيفر): نطابق الحجم والبصمة وبعدين نجهّز التركيب. من خيط خلفي. */
    @Synchronized
    fun onDownloadDone(ctx: Context, id: Long) {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (id != p.getLong("dl_id", -1)) return
        // اتعالج قبل كده (الريسيفر والمتابعة من الشاشة ممكن يجيوا مع بعض)
        val doneBuild = p.getLong("ready_build", 0)
        if (doneBuild != 0L && doneBuild == p.getLong("dl_build", 0) && p.getString("ready_path", null)?.let { File(it).exists() } == true) return
        val dm = ctx.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        val ok = dm.query(DownloadManager.Query().setFilterById(id)).use { c ->
            c.moveToFirst() && c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS)) == DownloadManager.STATUS_SUCCESSFUL
        }
        val path = p.getString("dl_path", null)
        val build = p.getLong("dl_build", 0)
        val f = path?.let { File(it) }
        var valid = ok && f != null && f.exists()
        val size = p.getLong("dl_size", 0)
        if (valid && size > 0 && f!!.length() != size) valid = false
        val want = p.getString("dl_sha", null)
        if (valid && want != null && sha256(f!!) != want) valid = false
        if (!valid) {
            f?.delete()
            p.edit().putInt("dl_fails", p.getInt("dl_fails", 0) + 1).apply()
            return
        }
        p.edit().putLong("ready_build", build).putString("ready_path", path).putInt("dl_fails", 0).apply()
        installReady(ctx)
    }

    private fun sha256(f: File): String {
        val md = MessageDigest.getInstance("SHA-256")
        f.inputStream().use { input ->
            val buf = ByteArray(64 * 1024)
            while (true) {
                val n = input.read(buf)
                if (n < 0) break
                md.update(buf, 0, n)
            }
        }
        return md.digest().joinToString("") { "%02x".format(it) }
    }

    /**
     * بنركّب النسخة الجاهزة لو: التطبيق في الخلفية، ومفيش صوت شغال (التركيب بيقفل التطبيق)، والإذن متاح،
     * ولسه ماجرّبناش نركّب النسخة دي (عشان مانكرّرش لو المستخدم رفض).
     */
    @Synchronized
    fun installReady(ctx: Context) {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val path = p.getString("ready_path", null) ?: return
        val build = p.getLong("ready_build", 0)
        val f = File(path)
        if (!f.exists() || build <= installedBuild(ctx)) {
            f.delete()
            p.edit().remove("ready_path").remove("ready_build").apply()
            return
        }
        // المستخدم ضغط «تحديث» بنفسه: نركّب أول ما التنزيل يخلص حتى لو التطبيق مفتوح أو فيه صوت
        val user = p.getLong("user_build", 0) == build
        if ((foreground && !user) || !canInstall(ctx) || pendingActive(ctx)) return
        val am = ctx.getSystemService(AudioManager::class.java)
        if (!user && am != null && am.isMusicActive) return
        if (p.getLong("tried", 0) >= build) return
        p.edit().putLong("tried", build).apply()
        val r = commit(ctx, f)
        if (r != "started") notifyAvailable(ctx, p.getString("dl_name", "") ?: "")
    }

    /**
     * المستخدم ضغط «تحديث الآن»: التنزيل بيتم في الخلفية عن طريق النظام (DownloadManager)، فبيكمّل حتى لو قفل النافذة أو خرج من التطبيق،
     * وأول ما يخلص بيتفتح التركيب. "started" أو "needs_permission" (فتحنا إعداد «تثبيت من هذا المصدر») أو "error:سبب".
     */
    fun startUserDownload(activity: Activity, build: Long, name: String, url: String, size: Long, sha: String?): String {
        val ctx = activity.applicationContext
        if (!url.startsWith("https://")) return "error:url"
        if (!canInstall(ctx)) {
            openInstallSettings(ctx)
            return "needs_permission"
        }
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        p.edit().putLong("user_build", build).putLong("tried", 0).putInt("dl_fails", 0).apply()
        return if (startDownload(ctx, build, name, url, size, sha, explicit = true)) "started" else "error:download"
    }

    /** حالة تنزيل التحديث: "idle" أو "downloading:٠..١٠٠" أو "ready" أو "failed". */
    fun downloadState(ctx: Context): String {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val build = p.getLong("user_build", 0)
        if (build == 0L || build <= installedBuild(ctx)) return "idle"
        val ready = p.getString("ready_path", null)
        if (p.getLong("ready_build", 0) == build && ready != null && File(ready).exists()) return "ready"
        if (p.getLong("dl_build", 0) != build) return "idle"
        val dm = ctx.getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
        return try {
            dm.query(DownloadManager.Query().setFilterById(p.getLong("dl_id", -1))).use { c ->
                if (!c.moveToFirst()) return "idle"
                when (c.getInt(c.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))) {
                    DownloadManager.STATUS_FAILED -> "failed"
                    DownloadManager.STATUS_SUCCESSFUL -> if (p.getInt("dl_fails", 0) > 0) "failed" else {
                        // التنزيل خلص بس إشعار النظام ماوصلش (أو لسه): نكمّل بنفسنا من هنا بدل ما نفضل واقفين على ١٠٠٪
                        val id = p.getLong("dl_id", -1)
                        Thread { try { onDownloadDone(ctx, id) } catch (_: Exception) {} }.start()
                        "downloading:100"
                    }
                    else -> {
                        val got = c.getLong(c.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
                        val total = c.getLong(c.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES)).let { if (it > 0) it else p.getLong("dl_size", 0) }
                        "downloading:${if (total > 0) (got * 100 / total).toInt().coerceIn(0, 99) else 0}"
                    }
                }
            }
        } catch (_: Exception) {
            "idle"
        }
    }

    /** يمسح نسخ قديمة بعد ما التطبيق يتحدّث. */
    fun cleanup(ctx: Context) {
        val p = ctx.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        if (p.getLong("ready_build", 0) in 1..installedBuild(ctx)) {
            updatesDir(ctx).listFiles()?.forEach { it.delete() }
            p.edit().remove("ready_path").remove("ready_build").apply()
        }
    }

    /** يفتح جلسة تركيب بالملف. "started" أو "error:سبب". USER_ACTION_NOT_REQUIRED لأندرويد ١٢+ (التركيب بدون موافقة لو النظام سمح). */
    private fun commit(ctx: Context, file: File): String = try {
        val installer = ctx.packageManager.packageInstaller
        // جلسات قديمة معلّقة (رفضتها أو اتقفلت): نلغيها عشان ماتتعارضش مع الجديدة
        try {
            for (info in installer.mySessions) installer.abandonSession(info.sessionId)
        } catch (_: Exception) {
        }
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(ctx.packageName)
        if (Build.VERSION.SDK_INT >= 31) params.setRequireUserAction(PackageInstaller.SessionParams.USER_ACTION_NOT_REQUIRED)
        val id = installer.createSession(params)
        installer.openSession(id).use { session ->
            file.inputStream().use { input ->
                session.openWrite("hamset.apk", 0, file.length()).use { out ->
                    input.copyTo(out)
                    session.fsync(out)
                }
            }
            // لازم يكون قابل للتعديل: النظام بيحط فيه حالة التركيب
            val result = PendingIntent.getBroadcast(
                ctx, id,
                Intent(ctx, InstallReceiver::class.java).setAction(INSTALL_ACTION),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE,
            )
            setPending(ctx, true)
            session.commit(result.intentSender)
        }
        recordStatus(ctx, "بدأ التركيب")
        "started"
    } catch (e: Exception) {
        setPending(ctx, false)
        recordStatus(ctx, "تعذّر فتح التركيب: ${e.message ?: e.javaClass.simpleName}")
        "error:${e.message ?: e.javaClass.simpleName}"
    }

    /** إشعار «التحديث جاهز، اضغط للتثبيت» لما النظام يطلب موافقة والتطبيق في الخلفية (مينفعش نفتح شاشة من الخلفية). */
    fun notifyConfirm(ctx: Context, confirm: Intent) {
        val nm = ctx.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 33 && !nm.areNotificationsEnabled()) return
        nm.createNotificationChannel(NotificationChannel(CHANNEL, "تحديثات التطبيق", NotificationManager.IMPORTANCE_HIGH))
        val pi = PendingIntent.getActivity(ctx, 33, confirm, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val n = Notification.Builder(ctx, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_cross)
            .setContentTitle("التحديث جاهز")
            .setContentText("اضغط لتثبيت النسخة الجديدة من همسة حب")
            .setContentIntent(pi)
            .setAutoCancel(true)
            .build()
        try {
            nm.notify(NOTIFICATION_ID + 1, n)
        } catch (_: SecurityException) {
        }
    }

    // ─── التركيب ───

    /** "started" (ظهرت شاشة موافقة النظام)، "needs_permission" (فتحنا إعداد «تثبيت من هذا المصدر»)، أو "error:سبب". */
    fun install(activity: Activity, path: String): String {
        val ctx = activity.applicationContext
        if (!ctx.packageManager.canRequestPackageInstalls()) {
            try {
                activity.startActivity(Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:${ctx.packageName}")))
            } catch (_: Exception) {
            }
            return "needs_permission"
        }
        return commit(ctx, File(path))
    }
}

/** نتيجة التركيب: شاشة الموافقة بتتفتح من هنا، والفشل بيظهر برسالة. */
class InstallReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val status = intent.getIntExtra(PackageInstaller.EXTRA_STATUS, -1)
        val msg = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: ""
        when (status) {
            PackageInstaller.STATUS_PENDING_USER_ACTION -> {
                AppUpdates.recordStatus(context, "مستني موافقتك")
                val confirm = if (Build.VERSION.SDK_INT >= 33) {
                    intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
                } else {
                    @Suppress("DEPRECATION") intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)
                }
                confirm?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (AppUpdates.foreground) {
                    try {
                        context.startActivity(confirm)
                    } catch (_: Exception) {
                    }
                } else if (confirm != null) {
                    // التطبيق في الخلفية: أندرويد بيمنع فتح شاشة من هنا، فبنعمل إشعار يفتح شاشة الموافقة
                    AppUpdates.notifyConfirm(context, confirm)
                }
            }
            PackageInstaller.STATUS_SUCCESS -> {
                AppUpdates.setPending(context, false)
                AppUpdates.recordStatus(context, "اتركّب بنجاح")
            }
            PackageInstaller.STATUS_FAILURE_ABORTED -> {
                // أنت رفضت أو قفلت شاشة الموافقة (أو اتلغت بجلسة تانية): من غير رسالة مزعجة
                AppUpdates.setPending(context, false)
                AppUpdates.recordStatus(context, "اتلغى (رفض أو إغلاق شاشة الموافقة)")
            }
            else -> {
                AppUpdates.setPending(context, false)
                AppUpdates.recordStatus(context, "فشل ($status): $msg")
                Toast.makeText(context, "تعذّر تركيب التحديث: $msg", Toast.LENGTH_LONG).show()
            }
        }
    }
}


/** يشتغل كل ساعة: يفحص إصدارات GitHub ويعمل إشعار لو فيه نسخة جديدة، ويجدّد المنبّه. */
class UpdateCheckReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val app = context.applicationContext
        AppUpdates.schedule(app) // الدورة الجاية
        val pending = goAsync()
        Thread {
            try {
                AppUpdates.maybeNotify(app)
                AppUpdates.installReady(app)
            } catch (_: Exception) {
            } finally {
                pending.finish()
            }
        }.start()
    }
}


/** التنزيل في الخلفية خلص: نطابق الملف وندّيه لمثبّت النظام. */
class UpdateDownloadReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != DownloadManager.ACTION_DOWNLOAD_COMPLETE) return
        val id = intent.getLongExtra(DownloadManager.EXTRA_DOWNLOAD_ID, -1)
        val app = context.applicationContext
        val pending = goAsync()
        Thread {
            try {
                AppUpdates.onDownloadDone(app, id)
            } catch (_: Exception) {
            } finally {
                pending.finish()
            }
        }.start()
    }
}
