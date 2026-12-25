package app.waveleaf.mobile.library

import androidx.compose.animation.*
import androidx.compose.animation.core.tween
import androidx.compose.foundation.*
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.interaction.collectIsDraggedAsState
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalViewConfiguration
import androidx.compose.ui.platform.ViewConfiguration
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.*
import app.waveleaf.mobile.core.TitleIndex
import app.waveleaf.mobile.ui.Mark
import app.waveleaf.mobile.ui.Symbol
import kotlin.math.abs
import kotlin.math.ceil
import kotlinx.coroutines.launch

private const val HEADER = 1

@Composable
internal fun SongRail(index: TitleIndex, state: LazyListState, modifier: Modifier) {
    if (index.jumps.size < 2) return
    val colors = MaterialTheme.colorScheme
    var expanded by rememberSaveable { mutableStateOf(false) }
    val dragging by state.interactionSource.collectIsDraggedAsState()
    var requested by remember(index, expanded) { mutableIntStateOf(-1) }
    LaunchedEffect(dragging) { if (dragging) requested = -1 }
    val selected by
        remember(index, state) {
            derivedStateOf { index.sectionAt(state.firstVisibleItemIndex - HEADER) }
        }
    BoxWithConstraints(modifier.padding(end = 9.dp, top = 4.dp, bottom = 4.dp)) {
        if (maxHeight < 100.dp) return@BoxWithConstraints
        val height = minOf(maxHeight - 64.dp, 23.dp * index.jumps.size)
        val step = height / index.jumps.size
        var finger by remember(index, expanded) { mutableIntStateOf(-1) }
        Box(contentAlignment = Alignment.CenterEnd) {
            Column(
                Modifier.background(colors.primaryContainer, CircleShape),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                val label = if (expanded) "收起首字母索引" else "展开首字母索引"
                Box(
                    Modifier.width(38.dp)
                        .height(46.dp)
                        .clip(CircleShape)
                        .semantics { contentDescription = label }
                        .clickable(role = Role.Button) { expanded = !expanded },
                    contentAlignment = Alignment.Center,
                ) {
                    Crossfade(expanded, animationSpec = tween(140), label = "索引开关") { visible ->
                        if (visible) Mark(Symbol.Forward, colors.primary, 18)
                        else
                            Text(
                                "A–Z",
                                color = colors.primary,
                                fontWeight = FontWeight.Bold,
                                fontSize = with(LocalDensity.current) { 12.dp.toSp() },
                                lineHeight = with(LocalDensity.current) { 15.dp.toSp() },
                                maxLines = 1,
                            )
                    }
                }
                AnimatedVisibility(
                    visible = expanded,
                    enter =
                        fadeIn(tween(160)) +
                            expandVertically(tween(200), expandFrom = Alignment.Top),
                    exit =
                        fadeOut(tween(110)) +
                            shrinkVertically(tween(155), shrinkTowards = Alignment.Top),
                ) {
                    JumpTargets(
                        index,
                        state,
                        height,
                        step,
                        if (requested >= 0) requested else selected,
                    ) { slot ->
                        if (slot >= 0) requested = slot
                        finger = slot
                    }
                }
            }
            if (expanded && finger in index.jumps.indices) {
                val y = (54.dp + step * (finger + 0.5f) - 24.dp).coerceIn(0.dp, height + 8.dp)
                Box(
                    Modifier.align(Alignment.TopEnd)
                        .offset(x = (-48).dp, y = y)
                        .size(48.dp)
                        .background(colors.primary, CircleShape),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        index.jumps[finger].label,
                        color = colors.onPrimary,
                        fontWeight = FontWeight.Bold,
                        fontSize = with(LocalDensity.current) { 18.dp.toSp() },
                        maxLines = 1,
                    )
                }
            }
        }
    }
}

@Composable
private fun JumpTargets(
    index: TitleIndex,
    state: LazyListState,
    height: Dp,
    step: Dp,
    active: Int,
    preview: (Int) -> Unit,
) {
    val jumps = index.jumps
    val stride = ceil(16.dp / step).toInt().coerceAtLeast(1)
    val spacing = ceil(18.dp / step).toInt().coerceAtLeast(1)
    val glyphSize = with(LocalDensity.current) { 11.dp.toSp() }
    val line = with(LocalDensity.current) { 13.dp.toSp() }
    val scope = rememberCoroutineScope()
    val colors = MaterialTheme.colorScheme
    val platform = LocalViewConfiguration.current
    // Each initial is part of one continuous scrubber. The default 48 dp
    // expansion of an individual hit area can reach into the previous row
    // or even the close button above the first digit. Confine it to its slot.
    val config =
        remember(platform, step) {
            object : ViewConfiguration by platform {
                override val minimumTouchTargetSize = DpSize(38.dp, step)
            }
        }
    CompositionLocalProvider(LocalViewConfiguration provides config) {
        Column(
            Modifier.padding(top = 8.dp, bottom = 10.dp).height(height).width(38.dp).pointerInput(
                jumps,
                state,
            ) {
                awaitEachGesture {
                    var last = -1
                    fun jump(y: Float) {
                        val slot = (y / size.height * jumps.size).toInt().coerceIn(jumps.indices)
                        if (slot == last) return
                        last = slot
                        preview(slot)
                        state.requestScrollToItem(
                            if (slot == 0) 0 else jumps[slot].position + HEADER
                        )
                    }
                    val down = awaitFirstDown()
                    down.consume()
                    jump(down.position.y)
                    while (true) {
                        val change =
                            awaitPointerEvent().changes.firstOrNull { it.id == down.id } ?: break
                        if (!change.pressed || change.isConsumed) break
                        change.consume()
                        jump(change.position.y)
                    }
                    preview(-1)
                }
            },
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            jumps.forEachIndexed { i, jump ->
                Box(
                    Modifier.fillMaxWidth().weight(1f).semantics {
                        contentDescription = jump.label
                        selected = active == i
                        role = Role.Button
                        onClick(label = "跳至${jump.label}") {
                            preview(i)
                            preview(-1)
                            scope.launch {
                                state.animateScrollToItem(if (i == 0) 0 else jump.position + HEADER)
                            }
                            true
                        }
                    },
                    contentAlignment = Alignment.Center,
                ) {
                    if (active == i)
                        Box(
                            Modifier.width(29.dp)
                                .requiredHeight(18.dp)
                                .background(colors.primary, CircleShape)
                        )
                    if (i == active || (i % stride == 0 && abs(i - active) >= spacing)) {
                        Text(
                            jump.label,
                            Modifier.requiredHeight(15.dp).clearAndSetSemantics {},
                            color =
                                if (active == i) colors.onPrimary else colors.onPrimaryContainer,
                            fontSize = glyphSize,
                            lineHeight = line,
                            maxLines = 1,
                            fontWeight = FontWeight.SemiBold,
                        )
                    }
                }
            }
        }
    }
}
