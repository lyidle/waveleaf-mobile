package app.waveleaf.mobile.library

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.*
import androidx.compose.ui.unit.dp

@Composable
internal fun LoadingTracks() {
    val tint = MaterialTheme.colorScheme.surfaceVariant.copy(alpha = .65f)
    val shape = RoundedCornerShape(9.dp)
    Column(
        Modifier.fillMaxSize().padding(horizontal = 20.dp).semantics {
            contentDescription = "正在整理音乐库"
        }
    ) {
        Box(Modifier.height(52.dp), contentAlignment = Alignment.CenterStart) {
            Spacer(Modifier.width(108.dp).height(14.dp).background(tint, shape))
        }
        repeat(7) { row ->
            Row(
                Modifier.fillMaxWidth().height(72.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Spacer(Modifier.size(48.dp).background(tint, shape))
                Column(Modifier.padding(start = 12.dp)) {
                    Spacer(
                        Modifier.fillMaxWidth(.45f + (row % 3) * .09f)
                            .height(15.dp)
                            .background(tint, shape)
                    )
                    Spacer(Modifier.height(9.dp))
                    Spacer(
                        Modifier.fillMaxWidth(.32f + (row % 2) * .13f)
                            .height(11.dp)
                            .background(tint, shape)
                    )
                }
            }
        }
    }
}
