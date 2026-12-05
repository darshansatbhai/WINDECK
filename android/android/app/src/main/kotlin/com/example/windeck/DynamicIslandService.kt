package com.example.windeck

import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView

/**
 * Draws the WinDeck "dynamic island" pill as a system overlay so it stays
 * visible over the home screen and other apps while the phone is connected.
 *
 * The pill is black glass with a thin white rim, a status dot and the PC name.
 * Tapping it brings WinDeck back to the front.
 */
class DynamicIslandService : Service() {

    companion object {
        private const val ACTION_PREPARE = "com.example.windeck.island.PREPARE"
        private const val ACTION_SHOW = "com.example.windeck.island.SHOW"
        private const val ACTION_HIDE = "com.example.windeck.island.HIDE"

        private const val BG = "#0A0A0B"
        private const val RIM = "#26FFFFFF"
        private const val ACCENT = "#0A84FF"
        private const val DANGER = "#FF453A"

        /** True when the "display over other apps" permission is granted. */
        fun canDraw(context: Context): Boolean =
            Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                Settings.canDrawOverlays(context)

        fun show(
            context: Context,
            title: String,
            subtitle: String,
            connected: Boolean,
        ) {
            if (!canDraw(context)) return
            val intent = Intent(context, DynamicIslandService::class.java).apply {
                action = ACTION_SHOW
                putExtra("title", title)
                putExtra("subtitle", subtitle)
                putExtra("connected", connected)
            }
            runCatching { context.startService(intent) }
        }

        /**
         * Starts the service while the app is still in the foreground. Android 12+
         * refuses to start a service from the background, so priming it here is
         * what lets [show] work once the user leaves the app.
         */
        fun prepare(context: Context) {
            val intent = Intent(context, DynamicIslandService::class.java).apply {
                action = ACTION_PREPARE
            }
            runCatching { context.startService(intent) }
        }

        fun hide(context: Context) {
            val intent = Intent(context, DynamicIslandService::class.java).apply {
                action = ACTION_HIDE
            }
            runCatching { context.startService(intent) }
        }
    }

    private var windowManager: WindowManager? = null
    private var island: View? = null
    private var titleView: TextView? = null
    private var subtitleView: TextView? = null
    private var dotView: View? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_PREPARE -> Unit
            ACTION_HIDE -> removeIsland()
            ACTION_SHOW -> {
                val title = intent.getStringExtra("title") ?: "WinDeck"
                val subtitle = intent.getStringExtra("subtitle") ?: "Connected"
                val connected = intent.getBooleanExtra("connected", true)
                showIsland(title, subtitle, connected)
            }
        }
        return START_NOT_STICKY
    }

    private fun dp(value: Int): Int =
        (value * resources.displayMetrics.density).toInt()

    private fun showIsland(title: String, subtitle: String, connected: Boolean) {
        if (!canDraw(this)) {
            stopSelf()
            return
        }

        if (island == null) {
            val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
            val pill = buildPill(title, subtitle, connected)
            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.WRAP_CONTENT,
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                    WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
                else
                    @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                    WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS or
                    WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.TOP or Gravity.CENTER_HORIZONTAL
                y = dp(10)
            }

            val added = runCatching { wm.addView(pill, params) }.isSuccess
            if (!added) {
                stopSelf()
                return
            }

            windowManager = wm
            island = pill
            pill.alpha = 0f
            pill.scaleX = 0.72f
            pill.scaleY = 0.72f
            pill.animate().alpha(1f).scaleX(1f).scaleY(1f).setDuration(220).start()
        } else {
            titleView?.text = title
            subtitleView?.text = "· $subtitle"
            paintDot(connected)
        }
    }

    private fun buildPill(title: String, subtitle: String, connected: Boolean): LinearLayout {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(14), dp(8), dp(18), dp(8))
            background = GradientDrawable().apply {
                cornerRadius = dp(30).toFloat()
                setColor(Color.parseColor(BG))
                setStroke(dp(1), Color.parseColor(RIM))
            }
            elevation = dp(10).toFloat()
            isClickable = true
            setOnClickListener { openApp() }
        }

        dotView = View(this).apply {
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor(if (connected) ACCENT else DANGER))
            }
            layoutParams = LinearLayout.LayoutParams(dp(8), dp(8)).apply {
                rightMargin = dp(9)
            }
        }

        titleView = TextView(this).apply {
            text = title
            setTextColor(Color.WHITE)
            textSize = 12f
            maxLines = 1
            setTypeface(Typeface.create("sans-serif-medium", Typeface.NORMAL))
        }

        subtitleView = TextView(this).apply {
            text = "· $subtitle"
            setTextColor(Color.parseColor("#99FFFFFF"))
            textSize = 11.5f
            maxLines = 1
            setPadding(dp(5), 0, 0, 0)
        }

        root.addView(dotView)
        root.addView(titleView)
        root.addView(subtitleView)
        return root
    }

    private fun paintDot(connected: Boolean) {
        (dotView?.background as? GradientDrawable)?.setColor(
            Color.parseColor(if (connected) ACCENT else DANGER),
        )
    }

    private fun openApp() {
        val intent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        runCatching { startActivity(intent) }
    }

    private fun removeIsland() {
        val view = island
        if (view == null) {
            stopSelf()
            return
        }
        view.animate()
            .alpha(0f)
            .scaleX(0.72f)
            .scaleY(0.72f)
            .setDuration(160)
            .withEndAction {
                runCatching { windowManager?.removeView(view) }
                island = null
                titleView = null
                subtitleView = null
                dotView = null
                stopSelf()
            }
            .start()
    }

    override fun onDestroy() {
        island?.let { view -> runCatching { windowManager?.removeView(view) } }
        island = null
        super.onDestroy()
    }
}
