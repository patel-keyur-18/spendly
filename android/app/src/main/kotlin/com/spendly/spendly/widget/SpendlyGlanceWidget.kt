package com.spendly.spendly.widget

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.appWidgetBackground
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import androidx.glance.unit.ColorProvider
import com.spendly.spendly.MainActivity
import com.spendly.spendly.R
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import es.antonborri.home_widget.actionStartActivity
import org.json.JSONArray

/// Single responsive Glance widget (Android home widgets are resizable, so one
/// adaptive layout is idiomatic rather than three fixed sizes). Reads the same
/// snapshot the Flutter app writes via home_widget; a quick-add tap deep-links
/// into Quick Add (spendly://quickadd?category=<id>), handled in app.dart, and
/// a tap anywhere else opens the app.
class SpendlyGlanceWidget : GlanceAppWidget() {
    override val stateDefinition = HomeWidgetGlanceStateDefinition()

    override val sizeMode = SizeMode.Responsive(setOf(SMALL, TALL, WIDE, LARGE))

    private data class Quick(val id: Int, val icon: String, val name: String, val glyph: Int?)

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        provideContent { Body(context) }
    }

    @Composable
    private fun Body(context: Context) {
        val prefs = currentState<HomeWidgetGlanceState>().preferences
        val monthTotal = prefs.getString("monthTotal", "₹0") ?: "₹0"
        val todayTotal = prefs.getString("todayTotal", "₹0") ?: "₹0"
        val hasBudget = prefs.getString("hasBudget", "false") == "true"
        val budgetPct = (prefs.getString("budgetPct", "0") ?: "0").toIntOrNull() ?: 0
        val budgetLeft = prefs.getString("budgetLeft", "") ?: ""
        val quickAdd = parseQuick(prefs.getString("quickAdd", "[]") ?: "[]")

        val size = LocalSize.current
        val wide = size.width >= WIDE.width
        val tall = size.height >= TALL.height

        Column(
            modifier = GlanceModifier
                .fillMaxSize()
                .appWidgetBackground()
                .background(ImageProvider(R.drawable.spendly_widget_background))
                .clickable(actionStartActivity<MainActivity>(context))
                .padding(if (wide) 16.dp else 14.dp),
        ) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                if (wide && hasBudget) {
                    Image(
                        provider = ImageProvider(ring(context, budgetPct)),
                        contentDescription = "$budgetPct percent of your budget used",
                        modifier = GlanceModifier.size(RING_DP.dp),
                    )
                    Spacer(GlanceModifier.width(14.dp))
                }
                Column {
                    Line("This month", 13, soft = true)
                    Text(
                        monthTotal,
                        maxLines = 1,
                        style = TextStyle(
                            color = WHITE,
                            fontSize = (if (wide) 26 else 22).sp,
                            fontWeight = FontWeight.Bold,
                        ),
                    )
                    Line(if (hasBudget) "$budgetLeft left" else "$todayTotal today", 13)
                    if (hasBudget && (wide || tall)) Line("$todayTotal today", 13, soft = true)
                }
            }
            if (tall && quickAdd.isNotEmpty()) {
                Spacer(GlanceModifier.defaultWeight())
                Row(GlanceModifier.fillMaxWidth()) {
                    quickAdd.take(if (wide) 4 else 2).forEachIndexed { i, cat ->
                        if (i > 0) Spacer(GlanceModifier.width(8.dp))
                        QuickTile(context, cat, GlanceModifier.defaultWeight())
                    }
                }
            }
        }
    }

    @Composable
    private fun Line(text: String, sp: Int, soft: Boolean = false) = Text(
        text,
        maxLines = 1,
        style = TextStyle(color = if (soft) SOFT else WHITE, fontSize = sp.sp),
    )

    @Composable
    private fun QuickTile(context: Context, cat: Quick, modifier: GlanceModifier) {
        val drawn = cat.glyph?.let { glyph(context, it) }
        Box(
            contentAlignment = Alignment.Center,
            modifier = modifier
                .height(48.dp)
                .background(ImageProvider(R.drawable.spendly_widget_tile))
                .clickable(
                    actionStartActivity<MainActivity>(
                        context,
                        Uri.parse("spendly://quickadd?category=${cat.id}"),
                    ),
                ),
        ) {
            if (drawn != null) {
                Image(
                    provider = ImageProvider(drawn),
                    contentDescription = "Add ${cat.name}",
                    modifier = GlanceModifier.size(GLYPH_DP.dp),
                )
            } else {
                Text(cat.icon, style = TextStyle(fontSize = 20.sp))
            }
        }
    }

    /// The category's icon drawn from the app's own icon font. Null when the
    /// font or the glyph isn't there, and the emoji is shown instead.
    private fun glyph(context: Context, codePoint: Int): Bitmap? = try {
        val font = Typeface.createFromAsset(
            context.assets,
            "flutter_assets/fonts/MaterialIcons-Regular.otf",
        )
        val px = (GLYPH_DP * context.resources.displayMetrics.density).toInt()
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = font
            textSize = px.toFloat()
            color = android.graphics.Color.WHITE
        }
        val text = String(Character.toChars(codePoint))
        if (paint.measureText(text) <= 0f) {
            null
        } else {
            Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888).also {
                // Icon glyphs fill the em square; the ascent puts its top at 0.
                Canvas(it).drawText(text, 0f, -paint.fontMetrics.ascent, paint)
            }
        }
    } catch (e: Exception) {
        null
    }

    /// The budget ring, which Glance has no shape for.
    private fun ring(context: Context, percent: Int): Bitmap {
        val density = context.resources.displayMetrics.density
        val px = (RING_DP * density).toInt()
        val stroke = 8 * density
        val bitmap = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val arc = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = stroke
            strokeCap = Paint.Cap.ROUND
            color = 0x3DFFFFFF
        }
        val box = RectF(stroke / 2, stroke / 2, px - stroke / 2, px - stroke / 2)
        canvas.drawOval(box, arc)
        arc.color = android.graphics.Color.WHITE
        if (percent > 0) canvas.drawArc(box, -90f, 360f * percent.coerceAtMost(100) / 100, false, arc)
        val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = android.graphics.Color.WHITE
            textAlign = Paint.Align.CENTER
            textSize = 15 * density
            typeface = Typeface.DEFAULT_BOLD
        }
        canvas.drawText("$percent%", px / 2f, px / 2f - (label.ascent() + label.descent()) / 2, label)
        return bitmap
    }

    private fun parseQuick(json: String): List<Quick> {
        return try {
            val arr = JSONArray(json)
            (0 until arr.length()).map {
                val o = arr.getJSONObject(it)
                Quick(
                    id = o.getInt("id"),
                    icon = o.getString("icon"),
                    name = o.optString("name"),
                    glyph = if (o.has("glyph")) o.getInt("glyph") else null,
                )
            }
        } catch (e: Exception) {
            emptyList()
        }
    }

    private companion object {
        val SMALL = DpSize(110.dp, 90.dp)
        val TALL = DpSize(110.dp, 160.dp)
        val WIDE = DpSize(230.dp, 90.dp)
        val LARGE = DpSize(230.dp, 160.dp)
        const val RING_DP = 68
        const val GLYPH_DP = 24
        val WHITE = ColorProvider(Color.White)
        val SOFT = ColorProvider(Color(0xD9FFFFFF))
    }
}
