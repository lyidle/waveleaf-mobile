package app.waveleaf.mobile.ui

import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.*
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.*
import androidx.compose.ui.semantics.*
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.*
import app.waveleaf.mobile.core.CollectionRules

@Composable
fun LibraryHeading(
    title: String,
    chooseLabel: String,
    choose: () -> Unit,
    actions: @Composable RowScope.() -> Unit,
) {
    Row(
        Modifier.fillMaxWidth()
            .padding(start = 12.dp, end = 8.dp, top = 6.dp, bottom = 4.dp)
            .heightIn(min = 56.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.weight(1f)) {
            Row(
                Modifier.clip(RoundedCornerShape(16.dp))
                    .clickable(onClickLabel = chooseLabel, role = Role.Button, onClick = choose)
                    .heightIn(min = 48.dp)
                    .padding(horizontal = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(5.dp),
            ) {
                BasicText(
                    title,
                    Modifier.weight(1f, fill = false),
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    style =
                        MaterialTheme.typography.headlineSmall.copy(
                            color = LocalContentColor.current,
                            fontWeight = FontWeight.Bold,
                        ),
                    autoSize =
                        TextAutoSize.StepBased(
                            minFontSize = 15.sp,
                            maxFontSize = 24.sp,
                            stepSize = 1.sp,
                        ),
                )
                Mark(Symbol.Down, MaterialTheme.colorScheme.onSurfaceVariant, 18)
            }
        }
        actions()
    }
}

@Composable
fun CollectionNameDialog(
    title: String,
    initial: String,
    existing: List<String>,
    dismiss: () -> Unit,
    save: (String) -> Unit,
) {
    var text by remember(initial) { mutableStateOf(initial) }
    val name =
        CollectionRules.name(java.text.Normalizer.normalize(text, java.text.Normalizer.Form.NFC))
    val taken = name != null && existing.any { it.equals(name, ignoreCase = true) }
    val valid = name != null && !taken && initial != name
    val request = remember { FocusRequester() }
    val submit = { if (valid) save(requireNotNull(name)) }
    AlertDialog(
        onDismissRequest = dismiss,
        title = { Text(title) },
        text = {
            OutlinedTextField(
                text,
                { text = it },
                Modifier.fillMaxWidth().focusRequester(request),
                label = { Text("名称") },
                singleLine = true,
                isError = taken || text.isNotEmpty() && name == null,
                supportingText = {
                    when {
                        taken -> Text("名称已存在")
                        text.isNotEmpty() && name == null -> Text("请输入 1 到 64 个字符，避免文件名中的特殊符号")
                    }
                },
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Done),
                keyboardActions = KeyboardActions(onDone = { submit() }),
            )
            LaunchedEffect(Unit) { request.requestFocus() }
        },
        dismissButton = { TextButton(dismiss) { Text("取消") } },
        confirmButton = {
            TextButton(submit, enabled = valid) { Text(if (initial.isEmpty()) "新建" else "保存") }
        },
    )
}
