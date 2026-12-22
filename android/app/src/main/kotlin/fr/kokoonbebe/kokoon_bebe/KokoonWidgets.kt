package fr.kokoonbebe.kokoon_bebe

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

private fun open(context: Context, path: String?): PendingIntent =
    HomeWidgetLaunchIntent.getActivity(
        context,
        MainActivity::class.java,
        path?.let { Uri.parse("kokoon://$it") },
    )

/** Widget « Raccourcis » : Consulter, repas, dodo, change. */
class KokoonQuickWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.kokoon_widget_quick).apply {
                setOnClickPendingIntent(R.id.kk_q_consult, open(context, "consult"))
                setOnClickPendingIntent(R.id.kk_q_meal, open(context, "meal"))
                setOnClickPendingIntent(R.id.kk_q_sleep, open(context, "sleep"))
                setOnClickPendingIntent(R.id.kk_q_diaper, open(context, "diaper"))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

/** Widget « Le mot de bébé » : qui vient me chercher ce soir. */
class KokoonBabyWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.kokoon_widget_baby).apply {
                setTextViewText(
                    R.id.kk_baby,
                    widgetData.getString("kk_baby", "Ouvrez Kokoon pour avoir de mes nouvelles !"),
                )
                setTextViewText(R.id.kk_baby_more, widgetData.getString("kk_rdv", ""))
                setOnClickPendingIntent(R.id.kk_root, open(context, null))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
