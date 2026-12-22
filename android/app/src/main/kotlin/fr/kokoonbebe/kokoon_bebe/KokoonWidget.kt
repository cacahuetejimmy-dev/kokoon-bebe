package fr.kokoonbebe.kokoon_bebe

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Widget d'écran d'accueil : garde du jour, heure de départ, prochain RDV, prises. */
class KokoonWidget : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.kokoon_widget).apply {
                setTextViewText(R.id.kk_title, widgetData.getString("kk_title", "Kokoon Bébé"))
                setTextViewText(
                    R.id.kk_care,
                    widgetData.getString("kk_care", "Ouvrez l'appli pour afficher la garde"),
                )
                val leave = widgetData.getString("kk_leave", "") ?: ""
                setTextViewText(R.id.kk_leave, leave)
                setViewVisibility(R.id.kk_leave_row, if (leave.isEmpty()) View.GONE else View.VISIBLE)
                setTextViewText(R.id.kk_rdv, widgetData.getString("kk_rdv", ""))
                setTextViewText(R.id.kk_doses, widgetData.getString("kk_doses", ""))
                setOnClickPendingIntent(
                    R.id.kk_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
                )
                // Gros bouton rouge : ouvre directement la consultation.
                setOnClickPendingIntent(
                    R.id.kk_consult,
                    HomeWidgetLaunchIntent.getActivity(
                        context,
                        MainActivity::class.java,
                        Uri.parse("kokoon://consult"),
                    ),
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
