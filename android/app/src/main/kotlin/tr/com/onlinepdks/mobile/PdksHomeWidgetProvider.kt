package tr.com.onlinepdks.mobile

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Ana ekran widget'ı. Veriler Dart tarafında HomeWidgetService ile yazılır:
 * w_title, w_value, w_subtitle, w_updated. Dokununca uygulama açılır.
 */
class PdksHomeWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.pdks_home_widget).apply {
                setTextViewText(R.id.widget_title, widgetData.getString("w_title", "OnlinePDKS"))
                setTextViewText(R.id.widget_value, widgetData.getString("w_value", "—"))
                setTextViewText(R.id.widget_subtitle, widgetData.getString("w_subtitle", ""))
                setTextViewText(R.id.widget_updated, widgetData.getString("w_updated", ""))
                setOnClickPendingIntent(
                    R.id.widget_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
