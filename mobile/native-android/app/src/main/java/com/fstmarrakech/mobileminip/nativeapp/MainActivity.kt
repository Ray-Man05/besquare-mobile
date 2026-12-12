package com.fstmarrakech.mobileminip.nativeapp

import android.app.Activity
import android.os.Bundle

/**
 * Native Android entry point.
 *
 * This first milestone only proves the Kotlin/XML application structure.
 * Feature workflows will be implemented after the design-system phase.
 */
class MainActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        window.statusBarColor = getColor(R.color.bs_background)
        window.navigationBarColor = getColor(R.color.bs_background)
        window.decorView.systemUiVisibility =
            android.view.View.SYSTEM_UI_FLAG_LIGHT_STATUS_BAR or
                android.view.View.SYSTEM_UI_FLAG_LIGHT_NAVIGATION_BAR
    }
}
