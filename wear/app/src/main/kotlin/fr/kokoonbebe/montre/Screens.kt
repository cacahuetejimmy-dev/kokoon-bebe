package fr.kokoonbebe.montre

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.wear.compose.foundation.lazy.TransformingLazyColumn
import androidx.wear.compose.foundation.lazy.TransformingLazyColumnScope
import androidx.wear.compose.foundation.lazy.rememberTransformingLazyColumnState
import androidx.wear.compose.material3.AppScaffold
import androidx.wear.compose.material3.Button
import androidx.wear.compose.material3.ButtonDefaults
import androidx.wear.compose.material3.ColorScheme
import androidx.wear.compose.material3.FilledIconButton
import androidx.wear.compose.material3.IconButtonDefaults
import androidx.wear.compose.material3.MaterialTheme
import androidx.wear.compose.material3.ScreenScaffold
import androidx.wear.compose.material3.Text
import androidx.wear.compose.navigation.SwipeDismissableNavHost
import androidx.wear.compose.navigation.composable
import androidx.wear.compose.navigation.rememberSwipeDismissableNavController
import kotlinx.coroutines.delay

/** Couleurs de l'ambiance « Sombre » du téléphone, sur fond noir (écran AMOLED). */
private object K {
    val ink = Color(0xFFE6EDF5)
    val muted = Color(0xFFA3B2C2)
    val button = Color(0xFF1D3836)
    val active = Color(0xFF0E6E6B)
    val card = Color(0xFF172333)
    val warm = Color(0xFF3A2E1C)
}

private val colors = ColorScheme(
    primary = K.active,
    onPrimary = Color.White,
    onBackground = K.ink,
    onSurface = K.ink,
)

fun emptyText(ui: Ui): String = when {
    ui.phone?.problem == "signedOut" -> "Connectez-vous dans Kokoon Bébé sur le téléphone."
    ui.phone?.problem == "guest" -> "La montre est réservée aux comptes Maman et Papa."
    ui.phone != null -> "Ajoutez votre bébé dans l’appli du téléphone."
    ui.connected == false -> "Téléphone introuvable. Vérifiez le Bluetooth."
    else -> "Ouvrez Kokoon Bébé une fois sur le téléphone."
}

/** L'heure qui avance : chaque seconde pendant une tétée, sinon toutes les 15 s. */
@Composable
private fun now(fast: Boolean): Long {
    var t by remember { mutableLongStateOf(System.currentTimeMillis()) }
    LaunchedEffect(fast) {
        while (true) {
            t = System.currentTimeMillis()
            delay(if (fast) 1_000 else 15_000)
        }
    }
    return t
}

@Composable
fun KokoonWatchApp(store: Store, requested: String?, onOpened: () -> Unit) {
    val ui by store.ui.collectAsState()
    val nav = rememberSwipeDismissableNavController()
    val haptic = LocalHapticFeedback.current
    var saved by remember { mutableStateOf<String?>(null) }
    val kid = ui.kid

    fun log(message: String, op: String, vararg extra: Pair<String, Any>, stay: Boolean = false) {
        val k = kid ?: return
        store.add(Entry.of(k.id, op, System.currentTimeMillis(), *extra))
        haptic.performHapticFeedback(HapticFeedbackType.Confirm)
        if (!stay) {
            saved = message
            nav.popBackStack("home", inclusive = false)
        }
    }

    LaunchedEffect(requested, kid == null) {
        if (requested == null || kid == null) return@LaunchedEffect
        nav.popBackStack("home", inclusive = false)
        if (requested in listOf("meal", "sleep", "diaper")) nav.navigate(requested)
        onOpened()
    }

    MaterialTheme(colorScheme = colors) {
        AppScaffold {
            SwipeDismissableNavHost(nav, startDestination = "home") {
                composable("home") {
                    if (kid == null) Empty(ui) else Home(ui, kid, nav::navigate)
                }
                composable("kids") {
                    Page("Quel enfant ?") {
                        for (k in ui.kids) {
                            item {
                                Choice("👶", k.name) {
                                    store.choose(k.id)
                                    nav.popBackStack()
                                }
                            }
                        }
                    }
                }
                composable("meal") {
                    Page("Repas") {
                        item { Choice("🍼", "Biberon") { nav.navigate("bottle") } }
                        item {
                            Choice("🤱", if (kid?.feed == null) "Tétée" else "Tétée en cours") {
                                nav.navigate("breast")
                            }
                        }
                        item { Choice("🥣", "Vrai repas") { nav.navigate("solid") } }
                    }
                }
                composable("bottle") {
                    Bottle(kid?.lastMl ?: 120) { ml -> log("Biberon de $ml ml", "bottle", "ml" to ml) }
                }
                composable("solid") {
                    Page("Bébé a mangé…") {
                        for ((emoji, amount) in listOf(
                            "😋" to "Tout", "🙂" to "La moitié", "😐" to "Un peu", "🙅" to "Refusé",
                        )) {
                            item {
                                Choice(emoji, amount) { log("Repas", "meal", "amount" to amount) }
                            }
                        }
                    }
                }
                composable("breast") {
                    Breast(
                        kid?.feed,
                        onSide = { side ->
                            if (kid?.feed?.side == side) {
                                log("", "breastPause", stay = true)
                            } else {
                                log("", "breast", "side" to side, stay = true)
                            }
                        },
                        onEnd = { log("Tétée terminée", "breastEnd") },
                    )
                }
                composable("sleep") {
                    Sleep(
                        kid,
                        onStart = { log("Bonne sieste !", "sleepStart") },
                        onEnd = { log("Bien réveillé !", "sleepEnd") },
                    )
                }
                composable("diaper") {
                    Page("Change") {
                        item {
                            Choice("💧", "Pipi") {
                                log("Change", "diaper", "pee" to true, "stool" to false)
                            }
                        }
                        item {
                            Choice("💩", "Selles") {
                                log("Change", "diaper", "pee" to false, "stool" to true)
                            }
                        }
                        item {
                            Choice("🧷", "Les deux") {
                                log("Change", "diaper", "pee" to true, "stool" to true)
                            }
                        }
                    }
                }
            }
            saved?.let { Saved(it, ui.connected == false) { saved = null } }
        }
    }
}

/** Page défilante, avec un titre. */
@Composable
private fun Page(title: String, content: TransformingLazyColumnScope.() -> Unit) {
    val state = rememberTransformingLazyColumnState()
    ScreenScaffold(scrollState = state, contentPadding = PaddingValues(start = 14.dp, end = 14.dp, top = 30.dp, bottom = 44.dp)) { pad ->
        TransformingLazyColumn(
            state = state,
            contentPadding = pad,
            verticalArrangement = Arrangement.spacedBy(6.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            item { Title(title) }
            content()
        }
    }
}

@Composable
private fun Title(text: String) = Text(
    text,
    Modifier.padding(vertical = 5.dp).semantics { heading() },
    fontWeight = FontWeight.Bold,
    maxLines = 1,
    overflow = TextOverflow.Ellipsis,
)

@Composable
private fun Choice(emoji: String, label: String, onClick: () -> Unit) {
    Button(
        onClick = onClick,
        modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp),
        contentPadding = PaddingValues(horizontal = 14.dp, vertical = 6.dp),
        colors = ButtonDefaults.buttonColors(containerColor = K.button, contentColor = K.ink),
        icon = { Text(emoji, fontSize = 20.sp, modifier = Modifier.clearAndSetSemantics {}) },
        label = { Text(label, fontWeight = FontWeight.SemiBold) },
    )
}

@Composable
private fun Koko(size: Int) =
    Image(painterResource(R.drawable.koko), contentDescription = null, Modifier.size(size.dp))

@Composable
private fun Empty(ui: Ui) {
    ScreenScaffold {
        Column(
            Modifier.fillMaxSize().padding(horizontal = 26.dp),
            verticalArrangement = Arrangement.Center,
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Koko(58)
            Spacer(Modifier.height(6.dp))
            Text(emptyText(ui), textAlign = TextAlign.Center, fontSize = 15.sp)
        }
    }
}

@Composable
private fun Home(ui: Ui, kid: Kid, go: (String) -> Unit) {
    val now = now(fast = kid.feed?.side != null)
    val state = rememberTransformingLazyColumnState()
    val sleep = kid.sleepSince
    val feed = kid.feed
    ScreenScaffold(scrollState = state, contentPadding = PaddingValues(start = 12.dp, end = 12.dp, top = 28.dp, bottom = 44.dp)) { pad ->
        TransformingLazyColumn(
            state = state,
            contentPadding = pad,
            verticalArrangement = Arrangement.spacedBy(6.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            item {
                if (ui.kids.size > 1) {
                    Button(
                        onClick = { go("kids") },
                        modifier = Modifier.height(38.dp),
                        contentPadding = PaddingValues(horizontal = 16.dp),
                        colors = ButtonDefaults.buttonColors(
                            containerColor = Color.Transparent, contentColor = K.ink,
                        ),
                    ) { Text("${kid.name} ▾", fontWeight = FontWeight.Bold, maxLines = 1) }
                } else {
                    Title(kid.name)
                }
            }
            item {
                Row(
                    Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceEvenly,
                ) {
                    val fed = feed?.let { it.total("left", now) + it.total("right", now) }
                    Round("🍼", if (fed == null) "Repas" else clock(fed), fed != null) {
                        go(if (fed == null) "meal" else "breast")
                    }
                    Round(if (sleep == null) "😴" else "🌞", if (sleep == null) "Dodo" else "Réveil", sleep != null) {
                        go("sleep")
                    }
                    Round("🧷", "Change", false) { go("diaper") }
                }
            }
            kid.nextPick(now)?.let { p ->
                item { Speech("« ${pickText(p, now)} ! »") }
                if (p.leave != null && sameDay(p.at, now) && p.leave > now) {
                    item { Info("🚗", "Partir à", hour(p.leave)) }
                }
            }
            item {
                val r = kid.nextRdv(now)
                Info("🩺", r?.who ?: "Prochain RDV", if (r == null) "Aucun RDV prévu" else rdvText(r, now))
            }
            kid.nextDose(now)?.let { d ->
                item { Info("💊", d.name, "À donner à ${hour(d.at)}") }
            }
            if (sleep != null) item { Info("😴", "Dort", "depuis ${duration(now - sleep)}") }
            kid.lastMeal?.let { item { Info("🍼", "Dernier repas", ago(it, now)) } }
            kid.lastDiaper?.let { item { Info("🧷", "Dernier change", ago(it, now)) } }
            if (ui.pending.isNotEmpty()) {
                item {
                    val n = ui.pending.size
                    Speech(
                        if (ui.connected == false) {
                            "Je garde $n saisie${if (n > 1) "s" else ""}, à envoyer dès que le téléphone est proche."
                        } else {
                            "J’envoie $n saisie${if (n > 1) "s" else ""} au téléphone…"
                        },
                        koko = true,
                    )
                }
            }
        }
    }
}

private fun duration(ms: Long): String = ago(0, ms).removePrefix("il y a ").let {
    if (it == "à l’instant") "un instant" else it
}

@Composable
private fun Round(emoji: String, label: String, active: Boolean, onClick: () -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        FilledIconButton(
            onClick = onClick,
            modifier = Modifier.size(54.dp).semantics { contentDescription = label },
            colors = IconButtonDefaults.filledIconButtonColors(
                containerColor = if (active) K.active else K.button,
                contentColor = K.ink,
            ),
        ) { Text(emoji, fontSize = 24.sp, modifier = Modifier.clearAndSetSemantics {}) }
        Text(
            label,
            fontSize = 13.sp,
            fontWeight = FontWeight.Bold,
            modifier = Modifier.clearAndSetSemantics {},
        )
    }
}

/** Bulle : le mot de bébé, ou un message de Koko. */
@Composable
private fun Speech(text: String, koko: Boolean = false) {
    Row(
        Modifier.fillMaxWidth()
            .background(if (koko) K.card else K.warm, MaterialTheme.shapes.large)
            .padding(horizontal = 14.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(8.dp),
    ) {
        if (koko) Koko(30)
        Text(
            text,
            Modifier.weight(1f),
            fontSize = 15.sp,
            textAlign = if (koko) TextAlign.Start else TextAlign.Center,
        )
    }
}

@Composable
private fun Info(emoji: String, title: String, value: String) {
    Row(
        Modifier.fillMaxWidth()
            .background(K.card, MaterialTheme.shapes.large)
            .padding(horizontal = 14.dp, vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Text(emoji, fontSize = 20.sp, modifier = Modifier.clearAndSetSemantics {})
        Column(Modifier.weight(1f)) {
            Text(title, fontSize = 13.sp, color = K.muted, maxLines = 1, overflow = TextOverflow.Ellipsis)
            Text(value, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
        }
    }
}

@Composable
private fun Centered(content: @Composable () -> Unit) {
    ScreenScaffold {
        Column(
            Modifier.fillMaxSize().padding(horizontal = 18.dp),
            verticalArrangement = Arrangement.Center,
            horizontalAlignment = Alignment.CenterHorizontally,
        ) { content() }
    }
}

@Composable
private fun MainButton(label: String, onClick: () -> Unit) {
    Button(onClick = onClick) { Text(label, fontWeight = FontWeight.Bold) }
}

@Composable
private fun Bottle(start: Int, onSave: (Int) -> Unit) {
    var ml by rememberSaveable { mutableIntStateOf(start.coerceIn(10, 400)) }
    @Composable
    fun step(sign: String, label: String, by: Int) = FilledIconButton(
        onClick = { ml = (ml + by).coerceIn(10, 400) },
        modifier = Modifier.size(50.dp).semantics { contentDescription = label },
        colors = IconButtonDefaults.filledIconButtonColors(K.button, K.ink),
    ) { Text(sign, fontSize = 26.sp, modifier = Modifier.clearAndSetSemantics {}) }
    Centered {
        Text("Biberon", color = K.muted, fontWeight = FontWeight.Bold)
        Spacer(Modifier.height(8.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
            step("−", "10 ml de moins", -10)
            Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                Text("$ml", fontSize = 38.sp, fontWeight = FontWeight.Bold)
                Text("ml", fontSize = 14.sp, color = K.muted)
            }
            step("+", "10 ml de plus", 10)
        }
        Spacer(Modifier.height(10.dp))
        MainButton("Noter") { onSave(ml) }
    }
}

@Composable
private fun Breast(feed: Feed?, onSide: (String) -> Unit, onEnd: () -> Unit) {
    val now = now(fast = feed?.side != null)
    Centered {
        Text(
            when {
                feed == null -> "Quel sein ?"
                feed.side == null -> "En pause"
                else -> "Touchez pour la pause"
            },
            color = K.muted,
            fontSize = 14.sp,
            fontWeight = FontWeight.Bold,
        )
        Spacer(Modifier.height(8.dp))
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            for ((side, label) in listOf("left" to "Gauche", "right" to "Droit")) {
                Button(
                    onClick = { onSide(side) },
                    modifier = Modifier.weight(1f).height(76.dp),
                    contentPadding = PaddingValues(4.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = if (feed?.side == side) K.active else K.button,
                        contentColor = K.ink,
                    ),
                ) {
                    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                        Text(label, fontSize = 14.sp, fontWeight = FontWeight.Bold)
                        Text(clock(feed?.total(side, maxOf(now, feed.sideSince ?: 0)) ?: 0), fontSize = 20.sp)
                    }
                }
            }
        }
        if (feed != null) {
            Spacer(Modifier.height(8.dp))
            MainButton("Terminer", onEnd)
        }
    }
}

@Composable
private fun Sleep(kid: Kid?, onStart: () -> Unit, onEnd: () -> Unit) {
    val now = now(fast = false)
    val since = kid?.sleepSince
    Centered {
        Text(if (since == null) "😴" else "🌙", fontSize = 40.sp)
        Text(
            if (since == null) "${kid?.name ?: "Bébé"} s’endort ?" else "Dort depuis ${duration(now - since)}",
            textAlign = TextAlign.Center,
            fontSize = 16.sp,
        )
        Spacer(Modifier.height(12.dp))
        if (since == null) MainButton("Dodo maintenant", onStart) else MainButton("Réveil maintenant", onEnd)
    }
}

/** Koko confirme la saisie, puis s'efface tout seul. */
@Composable
private fun Saved(message: String, away: Boolean, onGone: () -> Unit) {
    LaunchedEffect(message) {
        delay(if (away) 2_600 else 1_500)
        onGone()
    }
    Box(Modifier.fillMaxSize().background(Color.Black), Alignment.Center) {
        Column(
            Modifier.padding(horizontal = 26.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Koko(72)
            Spacer(Modifier.height(6.dp))
            Text("C’est noté !", fontSize = 20.sp, fontWeight = FontWeight.Bold)
            Text(message, fontSize = 15.sp, color = K.muted, textAlign = TextAlign.Center)
            if (away) {
                Text(
                    "Envoi dès que le téléphone est proche.",
                    fontSize = 13.sp,
                    color = K.muted,
                    textAlign = TextAlign.Center,
                )
            }
        }
    }
}
