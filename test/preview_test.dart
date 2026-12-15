import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/screens/horoscope_screen.dart';
import 'package:shwe_yat/services/ad_service.dart';
import 'package:shwe_yat/services/analytics_service.dart';
import 'package:shwe_yat/services/horoscope_service.dart';
import 'package:shwe_yat/theme/app_theme.dart';

import 'package:shwe_yat/services/dream_service.dart';
import 'package:shwe_yat/services/holiday_service.dart';
import 'package:shwe_yat/app.dart';
void main(){
testWidgets('render offline Baydin with bundled typefaces',(t)async{
  SharedPreferences.setMockInitialValues({});
  await t.binding.setSurfaceSize(const Size(432,768));
  await t.runAsync(()async{
    Directory('preview').createSync();
    for(final (name,files) in [('Noto Sans Myanmar',['assets/fonts/NotoSansMyanmar-Regular.ttf','assets/fonts/NotoSansMyanmar-Bold.ttf']),('Inter',['assets/fonts/Inter_400Regular.ttf','assets/fonts/Inter_700Bold.ttf']),('MaterialIcons',['fonts/MaterialIcons-Regular.otf'])]){
      final loader=FontLoader(name);
      for(final file in files){loader.addFont(rootBundle.load(file));}
      await loader.load();
    }
  });

  final service=HoroscopeService();
  await service.load(rawJsonOverride:File('assets/data/horoscope_templates.json').readAsStringSync());
  final dreams=DreamService();
  await dreams.load(rawJsonOverride:File('assets/data/dreams.json').readAsStringSync());
  final holidays=HolidayService();
  await t.runAsync(()async{await holidays.load();});
  final key=GlobalKey();
  await t.pumpWidget(RepaintBoundary(key:key,child:ShweYatApp(
    initialProfile:UserProfile(onboardingCompleted:true,sign:MyanmarSign.mon,birthDate:DateTime(2000,1,3),city:CityPreset.fromId('ygn'),showLocalHolidays:true,themeMode:AppThemeMode.light),
    horoscopeService:service,dreamService:dreams,holidayService:holidays,enableNetworkOnBoot:false,
  )));
  Future<void> capture(String name)async{
    await t.pump();
    await t.pump(const Duration(seconds:1));
    await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:250));});
    await t.pump(const Duration(seconds:1));
    await t.runAsync(()async{
      final b=key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img=await b.toImage(pixelRatio:2.5);
      final bytes=await img.toByteData(format:ui.ImageByteFormat.png);
      File('preview/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });
  }
  await capture('01-Home');
  for(final (icon,name) in [(Icons.calendar_month_outlined,'02-Calendar'),(Icons.nights_stay_outlined,'03-Dreams'),(Icons.auto_awesome_outlined,'04-Baydin')]){
    await t.tap(find.descendant(of:find.byType(NavigationBar),matching:find.byIcon(icon)).first);
    await capture(name);
  }
  await t.tap(find.text('တစ်ပတ်စာ').first);
  await capture('05-Weekly');
  await t.tap(find.text('မဟာဘုတ်').first);
  await capture('06-Mahabote');
});
}
