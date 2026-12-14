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

void main(){
testWidgets('render offline Baydin with bundled typefaces',(t)async{
  SharedPreferences.setMockInitialValues({});
  await t.binding.setSurfaceSize(const Size(390,844));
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
  await service.history.load();
  final ads=AdService();
  for(final dark in [false,true]){
    final key=GlobalKey();
    await t.pumpWidget(RepaintBoundary(key:key, child:MaterialApp(debugShowCheckedModeBanner:false, theme:dark?ShweYatTheme.dark():ShweYatTheme.light(),home:Scaffold(body:HoroscopeScreen(
      profile:UserProfile(onboardingCompleted:true,sign:MyanmarSign.mon,birthDate:DateTime(2000,1,3),city:CityPreset.fromId('ygn'),showLocalHolidays:true),horoscopeService:service,adService:ads,analytics:LocalAnalyticsService(),
    )))));
    await t.pumpAndSettle();
    await t.runAsync(()async{
      final b=key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img=await b.toImage(pixelRatio:2);
      final bytes=await img.toByteData(format:ui.ImageByteFormat.png);
      File('preview/${dark?"dark":"light"}.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });
  }
});
}