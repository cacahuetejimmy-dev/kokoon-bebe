package fr.kokoonbebe.montre

import android.content.Context
import androidx.concurrent.futures.ResolvableFuture
import androidx.wear.protolayout.ActionBuilders
import androidx.wear.protolayout.ColorBuilders.argb
import androidx.wear.protolayout.DimensionBuilders.dp
import androidx.wear.protolayout.DimensionBuilders.expand
import androidx.wear.protolayout.DimensionBuilders.sp
import androidx.wear.protolayout.DimensionBuilders.wrap
import androidx.wear.protolayout.LayoutElementBuilders.Box
import androidx.wear.protolayout.LayoutElementBuilders.Column
import androidx.wear.protolayout.LayoutElementBuilders.FONT_WEIGHT_BOLD
import androidx.wear.protolayout.LayoutElementBuilders.FONT_WEIGHT_NORMAL
import androidx.wear.protolayout.LayoutElementBuilders.FontStyle
import androidx.wear.protolayout.LayoutElementBuilders.LayoutElement
import androidx.wear.protolayout.LayoutElementBuilders.Row
import androidx.wear.protolayout.LayoutElementBuilders.Spacer
import androidx.wear.protolayout.LayoutElementBuilders.TEXT_OVERFLOW_ELLIPSIZE
import androidx.wear.protolayout.LayoutElementBuilders.Text
import androidx.wear.protolayout.ModifiersBuilders.Background
import androidx.wear.protolayout.ModifiersBuilders.Clickable
import androidx.wear.protolayout.ModifiersBuilders.Corner
import androidx.wear.protolayout.ModifiersBuilders.Modifiers
import androidx.wear.protolayout.ModifiersBuilders.Semantics
import androidx.wear.protolayout.ResourceBuilders
import androidx.wear.protolayout.TimelineBuilders.Timeline
import androidx.wear.tiles.RequestBuilders
import androidx.wear.tiles.TileBuilders.Tile
import androidx.wear.tiles.TileService
import com.google.common.util.concurrent.ListenableFuture

/** Tuile : trois boutons, qui vient me chercher et le prochain RDV. */
class KokoonTileService : TileService() {
    override fun onTileRequest(
        requestParams: RequestBuilders.TileRequest,
    ): ListenableFuture<Tile> {
        val now = System.currentTimeMillis()
        val tile = Tile.Builder()
            .setResourcesVersion("1")
            // Recalculée toutes les demi-heures (« Ce soir » devient « Demain »).
            .setFreshnessIntervalMillis(30 * 60_000L)
            .setTileTimeline(
                Timeline.fromLayoutElement(tileLayout(this, Store.of(this).ui.value, now)),
            )
            .build()
        return ResolvableFuture.create<Tile>().apply { set(tile) }
    }

    override fun onTileResourcesRequest(
        requestParams: RequestBuilders.ResourcesRequest,
    ): ListenableFuture<ResourceBuilders.Resources> =
        ResolvableFuture.create<ResourceBuilders.Resources>().apply {
            set(ResourceBuilders.Resources.Builder().setVersion("1").build())
        }
}

private const val INK = 0xFFE6EDF5.toInt()
private const val SOFT = 0xFFA3B2C2.toInt()
private const val BUTTON = 0xFF1D3836.toInt()
private const val ACTIVE = 0xFF0E6E6B.toInt()

private fun text(value: String, size: Float, color: Int, lines: Int = 1, bold: Boolean = false) =
    Text.Builder()
        .setText(value)
        .setMaxLines(lines)
        .setOverflow(TEXT_OVERFLOW_ELLIPSIZE)
        .setFontStyle(
            FontStyle.Builder()
                .setSize(sp(size))
                .setColor(argb(color))
                .setWeight(if (bold) FONT_WEIGHT_BOLD else FONT_WEIGHT_NORMAL)
                .build(),
        )
        .build()

private fun open(context: Context, screen: String): Clickable = Clickable.Builder()
    .setId(screen)
    .setOnClick(
        ActionBuilders.LaunchAction.Builder()
            .setAndroidActivity(
                ActionBuilders.AndroidActivity.Builder()
                    .setPackageName(context.packageName)
                    .setClassName(MainActivity::class.java.name)
                    .addKeyToExtraMapping(
                        MainActivity.OPEN,
                        ActionBuilders.AndroidStringExtra.Builder().setValue(screen).build(),
                    )
                    .build(),
            )
            .build(),
    )
    .build()

private fun gap(size: Float) = Spacer.Builder().setWidth(dp(size)).setHeight(dp(size)).build()

private fun button(
    context: Context,
    emoji: String,
    label: String,
    screen: String,
    active: Boolean = false,
): LayoutElement = Column.Builder()
    .setModifiers(
        Modifiers.Builder()
            .setClickable(open(context, screen))
            .setSemantics(Semantics.Builder().setContentDescription(label).build())
            .build(),
    )
    .addContent(
        Box.Builder()
            .setWidth(dp(50f))
            .setHeight(dp(50f))
            .setModifiers(
                Modifiers.Builder()
                    .setBackground(
                        Background.Builder()
                            .setColor(argb(if (active) ACTIVE else BUTTON))
                            .setCorner(Corner.Builder().setRadius(dp(25f)).build())
                            .build(),
                    )
                    .build(),
            )
            .addContent(text(emoji, 22f, INK))
            .build(),
    )
    .addContent(gap(2f))
    .addContent(text(label, 12f, INK, bold = true))
    .build()

internal fun tileLayout(context: Context, ui: Ui, now: Long): LayoutElement {
    val kid = ui.kid
    val column = Column.Builder().setWidth(dp(178f)).setHeight(wrap())
    if (kid == null) {
        column
            .addContent(text("Kokoon Bébé", 16f, INK, bold = true))
            .addContent(gap(6f))
            .addContent(text(emptyText(ui), 13f, SOFT, lines = 5))
    } else {
        val sleeping = kid.sleepSince != null
        val pick = kid.nextPick(now)
        val rdv = kid.nextRdv(now)
        column
            .addContent(text(kid.name, 14f, SOFT, bold = true))
            .addContent(gap(4f))
            .addContent(
                Row.Builder()
                    .addContent(button(context, "🍼", "Repas", "meal", kid.feed != null))
                    .addContent(gap(6f))
                    .addContent(
                        button(
                            context,
                            if (sleeping) "🌞" else "😴",
                            if (sleeping) "Réveil" else "Dodo",
                            "sleep",
                            sleeping,
                        ),
                    )
                    .addContent(gap(6f))
                    .addContent(button(context, "🧷", "Change", "diaper"))
                    .build(),
            )
            .addContent(gap(6f))
        if (pick != null) {
            val who = pick.who?.let { "$it vient" } ?: "On vient"
            column
                .addContent(text("$who me chercher", 13f, INK, bold = true))
                .addContent(text("${day(pick.at, now)} à ${hour(pick.at)}", 13f, INK))
        }
        if (rdv != null) {
            column.addContent(gap(3f))
                .addContent(text("RDV ${day(rdv.at, now).lowercase()} ${hour(rdv.at)}", 12f, SOFT))
        }
    }
    return Box.Builder()
        .setWidth(expand())
        .setHeight(expand())
        .setModifiers(Modifiers.Builder().setClickable(open(context, "home")).build())
        .addContent(column.build())
        .build()
}
