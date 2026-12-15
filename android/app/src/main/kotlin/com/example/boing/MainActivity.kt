package com.example.boing

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
  private var pending: MethodChannel.Result? = null

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger,
      "boing/background_location").setMethodCallHandler { call, result ->
      if (call.method == "request") {
        requestBackgroundLocation(result)
      } else {
        result.notImplemented()
      }
    }
  }

  private fun requestBackgroundLocation(result: MethodChannel.Result) {
    if (granted()) {
      result.success(true)
      return
    }
    pending?.success(false)
    pending = result
    ActivityCompat.requestPermissions(this,
      arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION), REQUEST_CODE)
  }

  private fun granted() = Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
    ContextCompat.checkSelfPermission(this,
      Manifest.permission.ACCESS_BACKGROUND_LOCATION) ==
      PackageManager.PERMISSION_GRANTED

  override fun onRequestPermissionsResult(
    requestCode: Int,
    permissions: Array<String>,
    grantResults: IntArray,
  ) {
    super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    if (requestCode == REQUEST_CODE) {
      pending?.success(granted())
      pending = null
    }
  }

  companion object {
    private const val REQUEST_CODE = 4242
  }
}
