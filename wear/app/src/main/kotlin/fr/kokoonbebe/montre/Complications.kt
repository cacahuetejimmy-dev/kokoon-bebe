package fr.kokoonbebe.montre

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import androidx.wear.watchface.complications.data.ComplicationData
import androidx.wear.watchface.complications.data.ComplicationText
import androidx.wear.watchface.complications.data.ComplicationType
import androidx.wear.watchface.complications.data.CountUpTimeReference
import androidx.wear.watchface.complications.data.LongTextComplicationData
import androidx.wear.watchface.complications.data.MonochromaticImage
import androidx.wear.watchface.complications.data.MonochromaticImageComplicationData
import androidx.wear.watchface.complications.data.PlainComplicationText
import androidx.wear.watchface.complications.data.ShortTextComplicationData
import androidx.wear.watchface.complications.data.SmallImage
import androidx.wear.watchface.complications.data.SmallImageComplicationData
import androidx.wear.watchface.complications.data.SmallImageType
import androidx.wear.watchface.complications.data.TimeDifferenceComplicationText
import androidx.wear.watchface.complications.data.TimeDifferenceStyle
import androidx.wear.watchface.complications.datasource.ComplicationDataSourceService
import androidx.wear.watchface.complications.datasource.ComplicationRequest
import java.time.Instant

private fun plain(s: String) = PlainComplicationText.Builder(s).build()

private fun tap(context: Context, screen: String): PendingIntent = PendingIntent.getActivity(
    context,
    screen.hashCode(),
    Intent(context, MainActivity::class.java).putExtra(MainActivity.OPEN, screen),
    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
)

private fun mono(context: Context) =
    MonochromaticImage.Builder(Icon.createWithResource(context, R.drawable.ic_koko_mono)).build()

internal fun shortcutData(context: Context, type: ComplicationType): ComplicationData? {
    val label = plain("Ouvrir Kokoon")
    val action = tap(context, "home")
    return when (type) {
        ComplicationType.SMALL_IMAGE -> SmallImageComplicationData.Builder(
            SmallImage.Builder(
                Icon.createWithResource(context, R.drawable.koko),
                SmallImageType.ICON,
            ).setAmbientImage(Icon.createWithResource(context, R.drawable.ic_koko_mono)).build(),
            label,
        ).setTapAction(action).build()
        ComplicationType.MONOCHROMATIC_IMAGE ->
            MonochromaticImageComplicationData.Builder(mono(context), label)
                .setTapAction(action).build()
        ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(plain("Bébé"), label)
            .setMonochromaticImage(mono(context)).setTapAction(action).build()
        else -> null
    }
}

internal fun pickupData(
    context: Context,
    type: ComplicationType,
    pick: Pick?,
    now: Long,
): ComplicationData? {
    val action = tap(context, "home")
    val long = plain(pick?.let { pickText(it, now) } ?: "Pas de garde prévue")
    return when (type) {
        ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(
            // Sept lettres au plus sur un cadran.
            plain((pick?.who ?: if (pick == null) "–" else "Retour").take(7)),
            long,
        ).setTitle(pick?.let { plain(hour(it.at)) })
            .setMonochromaticImage(mono(context)).setTapAction(action).build()
        ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(long, long)
            .setMonochromaticImage(mono(context)).setTapAction(action).build()
        else -> null
    }
}

internal fun mealData(context: Context, type: ComplicationType, lastMeal: Long?): ComplicationData? {
    val action = tap(context, "meal")
    val value: ComplicationText = if (lastMeal == null) {
        plain("–")
    } else {
        // Le cadran fait avancer le temps tout seul, sans réveiller l'appli.
        TimeDifferenceComplicationText.Builder(
            TimeDifferenceStyle.SHORT_DUAL_UNIT,
            CountUpTimeReference(Instant.ofEpochMilli(lastMeal)),
        ).build()
    }
    val label = plain("Temps depuis le dernier repas")
    return when (type) {
        ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(value, label)
            .setTitle(plain("Repas")).setTapAction(action).build()
        ComplicationType.LONG_TEXT -> LongTextComplicationData.Builder(value, label)
            .setTitle(plain("Dernier repas")).setTapAction(action).build()
        else -> null
    }
}

private const val HOUR = 3_600_000L

/** Raccourci : ouvre Kokoon depuis le cadran. */
class ShortcutComplication : ComplicationDataSourceService() {
    override fun getPreviewData(type: ComplicationType) = shortcutData(this, type)

    override fun onComplicationRequest(
        request: ComplicationRequest,
        listener: ComplicationRequestListener,
    ) = listener.onComplicationData(shortcutData(this, request.complicationType))
}

/** Qui vient me chercher, et à quelle heure. */
class PickupComplication : ComplicationDataSourceService() {
    override fun getPreviewData(type: ComplicationType): ComplicationData? {
        val now = System.currentTimeMillis()
        return pickupData(this, type, Pick(now + 2 * HOUR, "Papa", "à la crèche", null), now)
    }

    override fun onComplicationRequest(
        request: ComplicationRequest,
        listener: ComplicationRequestListener,
    ) {
        val now = System.currentTimeMillis()
        val pick = Store.of(this).ui.value.kid?.nextPick(now)
        listener.onComplicationData(pickupData(this, request.complicationType, pick, now))
    }
}

/** Temps écoulé depuis le dernier repas. */
class LastMealComplication : ComplicationDataSourceService() {
    override fun getPreviewData(type: ComplicationType) =
        mealData(this, type, System.currentTimeMillis() - 2 * HOUR)

    override fun onComplicationRequest(
        request: ComplicationRequest,
        listener: ComplicationRequestListener,
    ) = listener.onComplicationData(
        mealData(this, request.complicationType, Store.of(this).ui.value.kid?.lastMeal),
    )
}
