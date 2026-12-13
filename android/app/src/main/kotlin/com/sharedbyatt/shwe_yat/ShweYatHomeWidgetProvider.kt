package com.sharedbyatt.shwe_yat

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class ShweYatHomeWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val yearWeekday = widgetData.getString(
            "mm_year_weekday",
            "ရွှေရက် • မြန်မာပြက္ခဒိန်",
        )
        val mmDate = widgetData.getString(
            "mm_date",
            "ယနေ့ ရက်စွဲ ကြည့်ရန် နှိပ်ပါ",
        )
        val badgeText = widgetData.getString("badge_text", "ရက်ရာဇာ")
        val weatherLine = widgetData.getString(
            "weather_line",
            "မိုးလေဝသ ကြည့်ရန် နှိပ်ပါ",
        )
        val brand = widgetData.getString("app_brand", "ရွှေရက်")

        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
        )

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_shwe_yat).apply {
                setTextViewText(R.id.widget_mm_year_weekday, yearWeekday)
                setTextViewText(R.id.widget_mm_date, mmDate)
                setTextViewText(R.id.widget_badge, badgeText)
                setTextViewText(R.id.widget_weather_line, weatherLine)
                setTextViewText(R.id.widget_brand, brand)
                setOnClickPendingIntent(R.id.widget_root, launchIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
