package com.healthylife.app

import android.content.Intent
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The app shows health records: keep them out of the app switcher
        // thumbnail and out of screen recordings.
        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    // Health Connect opens this screen to explain the steps permission, so the
    // app starts on the privacy policy instead of the dashboard.
    // Nullable: the base class returns null when the intent names no route,
    // and a null here means "use the app's own first screen".
    override fun getInitialRoute(): String? =
        if (explainsHealthPermission(intent)) PRIVACY_ROUTE else super.getInitialRoute()

    // The app was already running when Health Connect asked, so the policy is
    // pushed onto the stack that is already there.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        if (explainsHealthPermission(intent)) {
            flutterEngine?.navigationChannel?.pushRoute(PRIVACY_ROUTE)
        }
    }

    private fun explainsHealthPermission(intent: Intent?): Boolean =
        intent?.action == ACTION_SHOW_PERMISSIONS_RATIONALE ||
            intent?.action == ACTION_VIEW_PERMISSION_USAGE

    private companion object {
        const val PRIVACY_ROUTE = "/privacy"
        const val ACTION_SHOW_PERMISSIONS_RATIONALE =
            "androidx.health.ACTION_SHOW_PERMISSIONS_RATIONALE"
        const val ACTION_VIEW_PERMISSION_USAGE = "android.intent.action.VIEW_PERMISSION_USAGE"
    }
}
