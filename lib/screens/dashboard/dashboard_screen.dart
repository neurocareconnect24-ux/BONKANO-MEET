import 'package:flutter/material.dart';
import '../../core/legal/medical_disclaimer.dart';
import 'package:get/get.dart';
import 'package:bonkano_meet/api/auth_apis.dart';
import 'package:bonkano_meet/main.dart';
import 'package:bonkano_meet/screens/auth/model/login_response.dart';
import 'package:bonkano_meet/utils/constants.dart';
import 'package:bonkano_meet/utils/local_storage.dart';
import 'package:nb_utils/nb_utils.dart';
import '../../utils/app_common.dart';
import '../../utils/colors.dart';
import '../../utils/common_base.dart';
import '../booking/appointments_controller.dart';
import '../health_space/health_space_controller.dart';
import '../home/home_controller.dart';
import 'dashboard_controller.dart';
import 'components/menu.dart';

class DashboardScreen extends StatelessWidget {
  DashboardScreen({super.key});
  final DashboardController dashboardController = Get.put(DashboardController());

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      MedicalDisclaimer.showDisclaimerIfNeeded(context);
    });
    return DoublePressBackWidget(
      message: locale.value.pressBackAgainToExitApp,
      child: Scaffold(
        body: Obx(() => dashboardController.screen[dashboardController.currentIndex.value]),
        bottomNavigationBar: Obx(() {
          final currentIdx = dashboardController.currentIndex.value.clamp(0, bottomNavItems.length - 1);
          return Container(
            decoration: BoxDecoration(
              color: isDarkMode.value ? fullDarkCanvasColor : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDarkMode.value ? Colors.white12 : const Color(0xFFE2E8F0),
                  width: 1,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: BottomNavigationBar(
                type: BottomNavigationBarType.fixed,
                backgroundColor: Colors.transparent,
                elevation: 0,
                currentIndex: currentIdx,
                selectedItemColor: appColorPrimary,
                unselectedItemColor: const Color(0xFF64748B),
                showSelectedLabels: true,
                showUnselectedLabels: true,
                selectedFontSize: 11,
                unselectedFontSize: 11,
                selectedLabelStyle: boldTextStyle(size: 11, color: appColorPrimary),
                unselectedLabelStyle: primaryTextStyle(size: 11, color: const Color(0xFF64748B)),
                onTap: (index) {
                  // Tabs requiring login: appointment(1), teleconsultation(2), chat(3), healthSpace(4)
                  if (!isLoggedIn.value && (index >= 1 && index <= 4)) {
                    doIfLoggedIn(() {
                      handleChangeTabIndex(index);
                    });
                  } else {
                    handleChangeTabIndex(index);
                  }
                },
                items: List.generate(bottomNavItems.length, (index) {
                  final BottomBarItem navBar = bottomNavItems[index];
                  return BottomNavigationBarItem(
                    icon: Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Image.asset(
                        navBar.icon,
                        width: 22,
                        height: 22,
                        color: const Color(0xFF64748B),
                      ),
                    ),
                    activeIcon: Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Image.asset(
                        navBar.activeIcon,
                        width: 22,
                        height: 22,
                        color: appColorPrimary,
                      ),
                    ),
                    label: navBar.title.value,
                  );
                }),
              ),
            ),
          );
        }),
      ),
    );
  }

  void handleChangeTabIndex(int index) {
    dashboardController.selectedBottomNav(bottomNavItems[index]);
    dashboardController.currentIndex(index);
    try {
      if (index == 0) {
        HomeController hCont = Get.find();
        hCont.getDashboardDetail(isFromSwipeRefresh: true);
      } else if (isLoggedIn.value && index == 1) {
        AppointmentsController aCont = Get.find();
        aCont.getAppointmentList(showLoader: false);
      } else if (isLoggedIn.value && index == 2) {
        // Encounters/Consultations - data loaded by the screen itself
      } else if (isLoggedIn.value && index == 3) {
        HealthSpaceController hsCont = Get.find();
        hsCont.loadAllData();
      }
      if (index == 4 && isLoggedIn.value) {
        AuthServiceApis.viewProfile().then((data) {
          loginUserData(UserData(
            id: loginUserData.value.id,
            firstName: data.userData.firstName,
            lastName: data.userData.lastName,
            userName: "${data.userData.firstName} ${data.userData.lastName}",
            mobile: data.userData.mobile,
            email: data.userData.email,
            userRole: loginUserData.value.userRole,
            gender: data.userData.gender,
            dateOfBirth: data.userData.dateOfBirth,
            address: data.userData.address,
            apiToken: loginUserData.value.apiToken,
            profileImage: data.userData.profileImage,
            loginType: loginUserData.value.loginType,
          ));
          setValueToLocal(SharedPreferenceConst.USER_DATA, loginUserData.toJson());
        }).catchError((e) {
          toast(e.toString());
        });
      }
    } catch (e) {
      log('onItemSelected Err: $e');
    }
  }
}
