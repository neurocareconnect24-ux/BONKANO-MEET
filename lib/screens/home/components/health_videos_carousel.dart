import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nb_utils/nb_utils.dart';

import '../../../components/cached_image_widget.dart';
import '../../../utils/colors.dart';
import '../../../utils/view_all_label_component.dart';
import '../../dashboard/components/menu.dart';
import '../../dashboard/dashboard_controller.dart';
import '../../videos/model/medical_video_model.dart';
import '../../videos/services/video_apis.dart';
import '../../videos/videos_controller.dart';

class HealthVideosCarousel extends StatefulWidget {
  const HealthVideosCarousel({super.key});

  @override
  State<HealthVideosCarousel> createState() => _HealthVideosCarouselState();
}

class _HealthVideosCarouselState extends State<HealthVideosCarousel> {
  bool isLoading = true;
  List<MedicalVideo> videos = [];

  @override
  void initState() {
    super.initState();
    _fetchVideos();
  }

  Future<void> _fetchVideos() async {
    try {
      final res = await VideoServiceApis.getHealthVideos(page: 1, perPage: 5);
      videos = res.take(5).toList();
    } catch (e) {
      log('HealthVideosCarousel error: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void _openVideosTab({int? videoId}) {
    try {
      final dashCont = Get.find<DashboardController>();
      final videoIdx = bottomNavItems.indexWhere((e) => e.type == BottomItem.videos.name);
      if (videoIdx != -1) {
        dashCont.selectedBottomNav(bottomNavItems[videoIdx]);
        dashCont.currentIndex(videoIdx);
        if (videoId != null) {
          final vCont = Get.put(VideosController());
          vCont.jumpToVideoById(videoId);
        }
      }
    } catch (e) {
      log('HealthVideosCarousel openVideosTab error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || videos.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: ViewAllLabel(
            label: 'Conseils vidéos des praticiens',
            onTap: () => _openVideosTab(),
          ),
        ),
        10.height,
        SizedBox(
          height: 220,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: videos.length,
            separatorBuilder: (_, __) => 12.width,
            itemBuilder: (context, index) {
              final video = videos[index];
              return GestureDetector(
                onTap: () => _openVideosTab(videoId: video.id),
                child: Container(
                  width: 148,
                  decoration: boxDecorationDefault(
                    color: context.cardColor,
                    borderRadius: radius(14),
                  ),
                  child: ClipRRect(
                    borderRadius: radius(14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if ((video.thumbnailUrl ?? '').isNotEmpty)
                          CachedImageWidget(
                            url: video.thumbnailUrl!,
                            fit: BoxFit.cover,
                            width: 148,
                            height: 220,
                          )
                        else
                          Container(
                            color: appColorPrimary.withValues(alpha: 0.85),
                            child: const Center(
                              child: Icon(Icons.video_library_rounded, color: Colors.white54, size: 40),
                            ),
                          ),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.bottomCenter,
                              end: Alignment.topCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.82),
                                Colors.black.withValues(alpha: 0.15),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        Center(
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.52),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 10,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                video.title,
                                style: boldTextStyle(size: 12, color: Colors.white),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              4.height,
                              Text(
                                video.doctorName.isNotEmpty ? 'Dr. ${video.doctorName}' : 'Praticien Bonkano',
                                style: secondaryTextStyle(size: 10, color: Colors.white70),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        20.height,
      ],
    );
  }
}
