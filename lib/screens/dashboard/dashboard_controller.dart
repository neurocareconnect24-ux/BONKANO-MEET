// ignore_for_file: invalid_use_of_protected_member

import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nb_utils/nb_utils.dart';

import '../../api/auth_apis.dart';
import '../../generated/assets.dart';
import '../../main.dart';
import '../../utils/app_common.dart';
import '../../utils/common_base.dart';
import '../../utils/constants.dart';
import '../../utils/local_storage.dart';
import '../auth/other/settings_screen.dart';
import '../auth/profile/profile_controller.dart';
import '../auth/profile/profile_screen.dart';
import '../booking/appointments_screen.dart';
import '../chat_ia/chat_ia_screen.dart';
import '../videos/videos_controller.dart';
import '../videos/videos_screen.dart';
import '../home/home_screen.dart';
import 'components/menu.dart';

class DashboardController extends GetxController {
  RxInt currentIndex = 0.obs;
  RxBool isLoading = false.obs;
  StreamSubscription<Uri>? _deepLinkSub;

  Rx<BottomBarItem> selectedBottomNav = BottomBarItem(title: (locale.value.home).obs, icon: Assets.navigationIcHomeOutlined, activeIcon: Assets.navigationIcHomeFilled, type: BottomItem.home.name).obs;

  RxList<StatelessWidget> screen = [
    HomeScreen(),
    AppointmentsScreen(),
    ChatIAScreen(),
    VideosScreen(),
  ].obs;

  @override
  void onInit() {
    if (!isLoggedIn.value) {
      ProfileController().getAboutPageData();
    }
    getAppConfigurations().then((value) {
      Future.delayed(const Duration(seconds: 2), () {
        if (Get.context != null) {
          showForceUpdateDialog(Get.context!);
        }
      });
    });
    _initDeepLinks();
    super.onInit();
  }

  void _initDeepLinks() {
    try {
      final appLinks = AppLinks();
      appLinks.getInitialLink().then((uri) {
        if (uri != null) {
          _handleIncomingUri(uri);
        }
      });
      _deepLinkSub = appLinks.uriLinkStream.listen(_handleIncomingUri, onError: (e) {
        log('DeepLink stream error: $e');
      });
    } catch (e) {
      log('DeepLink init error: $e');
    }
  }

  void _handleIncomingUri(Uri uri) {
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    int? videoId;

    // bonkano://reels/{id} or bonkano://video/{id}
    if (uri.scheme.toLowerCase() == 'bonkano' && (uri.host == 'reels' || uri.host == 'video')) {
      if (segments.isNotEmpty) {
        videoId = int.tryParse(segments.first);
      }
    }
    // https://meet.bonkano.fr/reels/{id} or /video/{id}
    if (videoId == null && segments.length >= 2 && (segments[0] == 'reels' || segments[0] == 'video')) {
      videoId = int.tryParse(segments[1]);
    }

    if (videoId != null && videoId > 0) {
      final videoIdx = bottomNavItems.indexWhere((e) => e.type == BottomItem.videos.name);
      if (videoIdx != -1) {
        selectedBottomNav(bottomNavItems[videoIdx]);
        currentIndex(videoIdx);
        Get.put(VideosController()).jumpToVideoById(videoId);
      }
    }
  }

  @override
  void onClose() {
    _deepLinkSub?.cancel();
    super.onClose();
  }

  @override
  void onReady() {
    reloadBottomTabs();
    if (Get.context != null) {
      View.of(Get.context!).platformDispatcher.onPlatformBrightnessChanged = () {
        WidgetsBinding.instance.handlePlatformBrightnessChanged();
        try {
          final getThemeFromLocal = getValueFromLocal(SettingsLocalConst.THEME_MODE);
          if (getThemeFromLocal is int) {
            toggleThemeMode(themeId: getThemeFromLocal);
          }
        } catch (e) {
          log('getThemeFromLocal from cache E: $e');
        }
      };
    }
    super.onReady();
  }

  void reloadBottomTabs() {
    debugPrint('reloadBottomTabs ISLOGGEDIN.VALUE: ${isLoggedIn.value}');
    if (isLoggedIn.value) {
      screen.removeWhere((element) => element is SettingScreen);
      if (bottomNavItems.indexWhere((element) => element is ProfileScreen).isNegative) {
        screen.add(ProfileScreen());
      }
      screen.toSet();

      bottomNavItems.removeWhere((element) => element.type == BottomItem.settings.name);
      if (bottomNavItems.indexWhere((element) => element.type == BottomItem.profile.name).isNegative) {
        bottomNavItems.add(BottomBarItem(title: (locale.value.profile).obs, icon: Assets.navigationIcUserOutlined, activeIcon: Assets.navigationIcUserFilled, type: BottomItem.profile.name));
      }
      bottomNavItems.toSet();
    } else {
      screen.removeWhere((element) => element is ProfileScreen);
      screen.add(SettingScreen());
      screen.toSet();

      bottomNavItems.removeWhere((element) => element.type == BottomItem.profile.name);
      if (bottomNavItems.indexWhere((element) => element.type == BottomItem.settings.name).isNegative) {
        bottomNavItems.add(BottomBarItem(title: (locale.value.settings).obs, icon: Assets.iconsIcSettingOutlined, activeIcon: Assets.iconsIcSetting, type: BottomItem.settings.name));
      }
      bottomNavItems.toSet();
    }
    
    if (!appConfigs.value.enableChatGpt) {
      screen.removeWhere((element) => element is ChatIAScreen);
      bottomNavItems.removeWhere((element) => element.type == BottomItem.chat_ia.name);
    } else {
      if (bottomNavItems.indexWhere((element) => element.type == BottomItem.chat_ia.name).isNegative) {
        screen.insert(2, ChatIAScreen());
        bottomNavItems.insert(2, BottomBarItem(title: 'Chat IA'.obs, icon: Assets.iconsIcWrite, activeIcon: Assets.iconsIcWrite, type: BottomItem.chat_ia.name));
      }
    }

    selectedBottomNav(bottomNavItems[currentIndex.value]);
  }
}

///Get App Configuration Api
Future<void> getAppConfigurations() async {
  await AuthServiceApis.getAppConfigurations().then((value) async {
    appConfigs(value);

    /// Place ChatGPT Key Here
    chatGPTAPIkey = value.chatgptKey;
    
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().reloadBottomTabs();
    }
  }).onError((error, stackTrace) {
    toast(error.toString());
  });
}
