import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:stream_transform/stream_transform.dart';

import '../../api/core_apis.dart';
import '../../components/app_scaffold.dart';
import '../../components/cached_image_widget.dart';
import '../../components/loader_widget.dart';
import '../../main.dart';
import '../../utils/colors.dart';
import '../../utils/common_base.dart';
import '../../utils/empty_error_state_widget.dart';
import '../../utils/price_widget.dart';
import '../doctor/doctor_detail_screen.dart';
import '../doctor/model/doctor_list_res.dart';
import '../service/model/service_list_model.dart';
import '../service/service_detail_screen.dart';

class GlobalSearchController extends GetxController {
  final TextEditingController searchCont = TextEditingController();
  final StreamController<String> searchStream = StreamController<String>();

  RxBool isLoading = false.obs;
  RxBool hasSearchText = false.obs;
  RxInt activeTab = 0.obs; // 0 = Tout, 1 = Services, 2 = Médecins

  RxList<ServiceElement> services = <ServiceElement>[].obs;
  RxList<Doctor> doctors = <Doctor>[].obs;

  @override
  void onInit() {
    super.onInit();
    searchStream.stream.debounce(const Duration(milliseconds: 500)).listen((query) {
      performSearch(query);
    });
    performSearch('');
  }

  Future<void> performSearch(String rawQuery) async {
    final query = rawQuery.trim();
    isLoading(true);
    try {
      await Future.wait([
        CoreServiceApis.getServiceList(
          page: 1,
          perPage: 15,
          search: query,
          serviceList: services,
        ),
        CoreServiceApis.getDoctors(
          page: 1,
          perPage: 15,
          search: query,
          doctors: doctors,
          serviceId: null,
          clinicId: -1,
        ),
      ]);
    } catch (e) {
      log('GlobalSearchController performSearch error: $e');
    } finally {
      isLoading(false);
    }
  }

  @override
  void onClose() {
    searchStream.close();
    searchCont.dispose();
    super.onClose();
  }
}

class GlobalSearchScreen extends StatelessWidget {
  GlobalSearchScreen({super.key});

  final GlobalSearchController searchCont = Get.put(GlobalSearchController());

  @override
  Widget build(BuildContext context) {
    return AppScaffoldNew(
      appBartitleText: locale.value.searchDoctorOrService,
      scaffoldBackgroundColor: context.scaffoldBackgroundColor,
      appBarVerticalSize: Get.height * 0.12,
      isLoading: searchCont.isLoading,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: AppTextField(
              controller: searchCont.searchCont,
              textFieldType: TextFieldType.OTHER,
              textInputAction: TextInputAction.search,
              autoFocus: true,
              textStyle: primaryTextStyle(decorationColor: appColorPrimary),
              onChanged: (val) {
                searchCont.hasSearchText(val.trim().isNotEmpty);
                searchCont.searchStream.add(val);
              },
              onFieldSubmitted: (val) {
                hideKeyboard(context);
                searchCont.performSearch(val);
              },
              suffix: Obx(
                () => appCloseIconButton(
                  context,
                  size: 11,
                  onPressed: () {
                    hideKeyboard(context);
                    searchCont.searchCont.clear();
                    searchCont.hasSearchText(false);
                    searchCont.performSearch('');
                  },
                ).visible(searchCont.hasSearchText.value),
              ),
              decoration: inputDecorationWithOutBorder(
                context,
                hintText: locale.value.searchDoctorOrService,
                filled: true,
                fillColor: context.cardColor,
                prefixIcon: Icon(Icons.search_rounded, color: secondaryTextColor.withValues(alpha: 0.7), size: 22),
              ),
            ),
          ),
          Obx(
            () => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  _TabChip(
                    label: 'Tout (${searchCont.services.length + searchCont.doctors.length})',
                    selected: searchCont.activeTab.value == 0,
                    onTap: () => searchCont.activeTab(0),
                  ),
                  8.width,
                  _TabChip(
                    label: 'Services (${searchCont.services.length})',
                    selected: searchCont.activeTab.value == 1,
                    onTap: () => searchCont.activeTab(1),
                  ),
                  8.width,
                  _TabChip(
                    label: 'Médecins (${searchCont.doctors.length})',
                    selected: searchCont.activeTab.value == 2,
                    onTap: () => searchCont.activeTab(2),
                  ),
                ],
              ),
            ),
          ),
          8.height,
          Expanded(
            child: Obx(() {
              if (searchCont.isLoading.value && searchCont.services.isEmpty && searchCont.doctors.isEmpty) {
                return const LoaderWidget().center();
              }

              final showServices = searchCont.activeTab.value == 0 || searchCont.activeTab.value == 1;
              final showDoctors = searchCont.activeTab.value == 0 || searchCont.activeTab.value == 2;
              final visibleServices = showServices ? searchCont.services : <ServiceElement>[];
              final visibleDoctors = showDoctors ? searchCont.doctors : <Doctor>[];

              if (visibleServices.isEmpty && visibleDoctors.isEmpty) {
                return SingleChildScrollView(
                  child: NoDataWidget(
                    title: 'Aucun résultat trouvé',
                    subTitle: 'Essayez un autre mot-clé (ex. Neurologie, Psychiatrie, nom du médecin...)',
                    titleTextStyle: primaryTextStyle(),
                    imageWidget: const EmptyStateWidget(),
                    retryText: locale.value.reload,
                    onRetry: () => searchCont.performSearch(searchCont.searchCont.text),
                  ).paddingSymmetric(horizontal: 32, vertical: 48),
                );
              }

              return RefreshIndicator(
                onRefresh: () => searchCont.performSearch(searchCont.searchCont.text),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                  children: [
                    if (visibleServices.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Services (${visibleServices.length})',
                          style: boldTextStyle(size: 16),
                        ),
                      ),
                      ...visibleServices.map((service) => _ServiceSearchTile(service: service)),
                      12.height,
                    ],
                    if (visibleDoctors.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Médecins (${visibleDoctors.length})',
                          style: boldTextStyle(size: 16),
                        ),
                      ),
                      ...visibleDoctors.map((doctor) => _DoctorSearchTile(doctor: doctor)),
                    ],
                  ],
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? appColorPrimary : context.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? appColorPrimary : borderColor.withValues(alpha: 0.4)),
        ),
        child: Text(
          label,
          style: boldTextStyle(size: 12, color: selected ? Colors.white : textPrimaryColorGlobal),
        ),
      ),
    );
  }
}

class _ServiceSearchTile extends StatelessWidget {
  final ServiceElement service;

  const _ServiceSearchTile({required this.service});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        hideKeyboard(context);
        Get.to(() => ServiceDetailScreen(), arguments: service);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: boxDecorationDefault(color: context.cardColor, borderRadius: radius(12)),
        child: Row(
          children: [
            CachedImageWidget(
              url: service.serviceImage,
              width: 58,
              height: 58,
              fit: BoxFit.cover,
              radius: 10,
            ),
            12.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (service.categoryName.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: appColorPrimary.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        service.categoryName,
                        style: boldTextStyle(size: 10, color: Colors.white),
                      ),
                    ),
                  Text(
                    service.name,
                    style: boldTextStyle(size: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  4.height,
                  PriceWidget(price: service.payableAmount > 0 ? service.payableAmount : service.charges, size: 14),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: secondaryTextColor),
          ],
        ),
      ),
    );
  }
}

class _DoctorSearchTile extends StatelessWidget {
  final Doctor doctor;

  const _DoctorSearchTile({required this.doctor});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        hideKeyboard(context);
        Get.to(() => DoctorDetailScreen(), arguments: doctor);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: boxDecorationDefault(color: context.cardColor, borderRadius: radius(12)),
        child: Row(
          children: [
            CachedImageWidget(
              url: doctor.profileImage,
              width: 58,
              height: 58,
              fit: BoxFit.cover,
              circle: true,
            ),
            12.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctor.fullName,
                    style: boldTextStyle(size: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (doctor.expert.isNotEmpty) ...[
                    4.height,
                    Text(
                      doctor.expert,
                      style: secondaryTextStyle(size: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (doctor.experience.isNotEmpty) ...[
                    2.height,
                    Text(
                      doctor.experience,
                      style: secondaryTextStyle(size: 11, color: appColorPrimary),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: secondaryTextColor),
          ],
        ),
      ),
    );
  }
}
