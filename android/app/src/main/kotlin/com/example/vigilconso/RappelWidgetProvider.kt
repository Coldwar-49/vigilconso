package com.example.vigilconso

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Widget "Dernier rappel". Rend les prefs ecrites par la couche Dart
 * (rappel_id, titre, categorie, date_pub, synced_at) en RemoteViews.
 * Lecture defensive : toute valeur absente ou invalide mene a l'etat vide.
 */
class RappelWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val rid = widgetData.getString("rappel_id", null)
            ?.takeIf { it.isNotBlank() && it.all(Char::isDigit) }
        val titre = widgetData.getString("titre", null)?.takeIf { it.isNotBlank() }
        val categorie = widgetData.getString("categorie", null)?.takeIf { it.isNotBlank() }
        val datePub = widgetData.getString("date_pub", null)?.takeIf { it.isNotBlank() }
        val syncedAt = widgetData.getString("synced_at", null)?.takeIf { it.isNotBlank() }

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.rappel_widget)
            val uri: String

            if (rid != null && titre != null) {
                views.setViewVisibility(R.id.widget_empty, View.GONE)
                views.setViewVisibility(R.id.widget_category, View.VISIBLE)
                views.setViewVisibility(R.id.widget_title, View.VISIBLE)
                views.setViewVisibility(R.id.widget_date, View.VISIBLE)
                views.setTextViewText(R.id.widget_category, categorie ?: "")
                views.setTextViewText(R.id.widget_title, titre)
                views.setTextViewText(R.id.widget_date, datePub ?: "")
                if (syncedAt != null) {
                    views.setTextViewText(R.id.widget_synced, syncedAt)
                    views.setViewVisibility(R.id.widget_synced, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_synced, View.GONE)
                }
                views.setContentDescription(
                    R.id.widget_root,
                    context.getString(R.string.widget_cd_open_recall, titre, categorie ?: ""),
                )
                uri = "vigilconso://rappel?id=$rid"
            } else {
                views.setViewVisibility(R.id.widget_category, View.GONE)
                views.setViewVisibility(R.id.widget_title, View.GONE)
                views.setViewVisibility(R.id.widget_date, View.GONE)
                views.setViewVisibility(R.id.widget_synced, View.GONE)
                views.setViewVisibility(R.id.widget_empty, View.VISIBLE)
                views.setTextViewText(R.id.widget_empty, context.getString(R.string.widget_empty))
                views.setContentDescription(
                    R.id.widget_root,
                    context.getString(R.string.widget_cd_open_app),
                )
                uri = "vigilconso://home"
            }

            val minHeight = appWidgetManager.getAppWidgetOptions(id)
                .getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
            views.setInt(R.id.widget_title, "setMaxLines", if (minHeight >= 110) 3 else 2)

            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse(uri),
                ),
            )
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId), HomeWidgetPlugin.getData(context))
    }
}
