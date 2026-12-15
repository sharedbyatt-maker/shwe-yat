import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/ad_service.dart';
import 'config/ad_config.dart';
import 'widgets/adaptive_banner_ad.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final ids=[AdConfig.bannerUnitId,AdConfig.appOpenAdUnitId,AdConfig.interstitialUnitId,AdConfig.rewardedUnitId];
  if(!ids.every((id)=>id.startsWith('ca-app-pub-3940256099942544/'))) throw StateError('Only sample units allowed');
  final prefs=await SharedPreferences.getInstance();
  final attempt=prefs.getInt('attempt')??0;
  await prefs.clear();
  await prefs.setInt('attempt',attempt+1);
  await prefs.setBool('ads_session_seen',true);
  final ads=AdService();
  debugPrint('PROBE sample only, run $attempt');
  runApp(MaterialApp(home:Scaffold(body:SafeArea(child:ListenableBuilder(listenable:ads,builder:(context,_)=>Column(children:[
    AdaptiveBannerAdWidget(enabled:ads.canRequestAds && ads.isInitialized),
    const Text('Shwe Yat QA'),
  ]))))));
  await ads.initialize();
  debugPrint('PROBE consent=${ads.canRequestAds} SDK=${ads.isInitialized}');
  if(!ads.canRequestAds)return;
  ads.completedAction();
  ads.completedAction();
  await Future<void>.delayed(Duration(seconds:attempt==2?48:20));
  if(attempt==0){await ads.onResume();}
  if(attempt==1){debugPrint('PROBE reward result ${await ads.reward()}');}
  if(attempt==2){await ads.naturalBreak();}
  debugPrint('PROBE done');
}