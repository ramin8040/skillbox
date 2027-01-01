package com.skillbox.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

class SkillBoxWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "skillbox_widget_prefs"
        const val KEY_ITEMS_JSON = "pinned_items_json"
        const val KEY_LOCK_ENABLED = "lock_enabled"

        fun saveWidgetData(
            context: Context,
            items: List<Map<String, Any?>>,
            lockEnabled: Boolean
        ) {
            val arr = JSONArray()
            for (item in items.take(4)) {
                val obj = JSONObject()
                obj.put("id", item["id"]?.toString() ?: "")
                obj.put("title", item["title"]?.toString() ?: "")
                obj.put("platform", item["platform"]?.toString() ?: "")
                // Store body only when lock is disabled to avoid keeping secrets exposed for widget display
                obj.put("body", if (lockEnabled) "" else (item["body"]?.toString() ?: ""))
                arr.put(obj)
            }
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putString(KEY_ITEMS_JSON, arr.toString())
                .putBoolean(KEY_LOCK_ENABLED, lockEnabled)
                .apply()
        }

        fun refreshAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val component = ComponentName(context, SkillBoxWidgetProvider::class.java)
            val ids = manager.getAppWidgetIds(component)
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        private fun updateAppWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val lockEnabled = prefs.getBoolean(KEY_LOCK_ENABLED, false)
            val jsonStr = prefs.getString(KEY_ITEMS_JSON, "[]") ?: "[]"
            val items = try {
                JSONArray(jsonStr)
            } catch (_: Exception) {
                JSONArray()
            }

            val views = RemoteViews(context.packageName, R.layout.skillbox_widget)

            // Header opens main app
            val openAppIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openAppPending = PendingIntent.getActivity(
                context,
                9000,
                openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_header, openAppPending)
            views.setViewVisibility(
                R.id.widget_lock_badge,
                if (lockEnabled) View.VISIBLE else View.GONE
            )

            val rowIds = intArrayOf(R.id.widget_row_0, R.id.widget_row_1, R.id.widget_row_2, R.id.widget_row_3)
            val titleIds = intArrayOf(R.id.widget_title_0, R.id.widget_title_1, R.id.widget_title_2, R.id.widget_title_3)
            val subIds = intArrayOf(R.id.widget_sub_0, R.id.widget_sub_1, R.id.widget_sub_2, R.id.widget_sub_3)
            val iconIds = intArrayOf(R.id.widget_action_0, R.id.widget_action_1, R.id.widget_action_2, R.id.widget_action_3)

            if (items.length() == 0) {
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
                views.setOnClickPendingIntent(R.id.widget_empty, openAppPending)
                for (i in 0..3) {
                    views.setViewVisibility(rowIds[i], View.GONE)
                }
            } else {
                views.setViewVisibility(R.id.widget_empty, View.GONE)
                for (i in 0..3) {
                    if (i < items.length()) {
                        val obj = items.getJSONObject(i)
                        val id = obj.optString("id")
                        val title = obj.optString("title")
                        val platform = obj.optString("platform")
                        val body = obj.optString("body")

                        views.setViewVisibility(rowIds[i], View.VISIBLE)
                        views.setTextViewText(titleIds[i], title)

                        if (lockEnabled) {
                            views.setTextViewText(subIds[i], "قفل فعال • برای کپی باز کنید")
                            views.setImageViewResource(iconIds[i], R.drawable.ic_widget_lock)

                            val unlockIntent = Intent(context, MainActivity::class.java).apply {
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
                                putExtra(MainActivity.EXTRA_WIDGET_PROMPT_ID, id)
                            }
                            val pending = PendingIntent.getActivity(
                                context,
                                1000 + i,
                                unlockIntent,
                                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                            )
                            views.setOnClickPendingIntent(rowIds[i], pending)
                        } else {
                            val subText = if (platform.isNotEmpty()) "$platform • لمس برای کپی" else "لمس برای کپی"
                            views.setTextViewText(subIds[i], subText)
                            views.setImageViewResource(iconIds[i], R.drawable.ic_widget_copy)

                            val copyIntent = Intent(context, CopyPromptReceiver::class.java).apply {
                                action = CopyPromptReceiver.ACTION_COPY_PROMPT
                                putExtra(CopyPromptReceiver.EXTRA_PROMPT_BODY, body)
                            }
                            val pending = PendingIntent.getBroadcast(
                                context,
                                2000 + i,
                                copyIntent,
                                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                            )
                            views.setOnClickPendingIntent(rowIds[i], pending)
                        }
                    } else {
                        views.setViewVisibility(rowIds[i], View.GONE)
                    }
                }
            }

            manager.updateAppWidget(appWidgetId, views)
        }
    }
}
