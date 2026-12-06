import 'package:card_centering/apptheme/app_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../apptheme/app_colors.dart';
import '../apptheme/app_textstyle.dart';

class YouTubeVideoDialog extends StatefulWidget {
  final String videoUrl;

  const YouTubeVideoDialog({super.key, required this.videoUrl});

  @override
  State<YouTubeVideoDialog> createState() => _YouTubeVideoDialogState();
}

class _YouTubeVideoDialogState extends State<YouTubeVideoDialog> {
  YoutubePlayerController? _controller;
  bool isPlayerReady = false;
  bool hasValidVideo = false;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  void _initializePlayer() {
    // Only initialize if we have a valid video URL from remote config
    if (widget.videoUrl.isNotEmpty) {
      final videoId = YoutubePlayer.convertUrlToId(widget.videoUrl);
      if (videoId != null && videoId.isNotEmpty) {
        _controller = YoutubePlayerController(
          initialVideoId: videoId,
          flags: const YoutubePlayerFlags(
            hideControls: true,
            autoPlay: true,
            loop: true,
            mute: false,
            enableCaption: true,
            isLive: false,
          ),
        );
        hasValidVideo = true;
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
      child: Container(
        decoration: BoxDecoration(
          color: isDarkMode() ? AppColors.black1E1E1E : AppColors.whiteColor,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: isDarkMode() ? AppColors.grey2A2A2A : AppColors.greyEBEBEB,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
              decoration: BoxDecoration(
                color:
                    isDarkMode()
                        ? AppColors.black121212
                        : AppColors.whiteFAFAFA,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16.r),
                  topRight: Radius.circular(16.r),
                ),
                border: Border(
                  bottom: BorderSide(
                    color:
                        isDarkMode()
                            ? AppColors.grey2A2A2A
                            : AppColors.greyEBEBEB,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Tutorial Video',
                    style: AppTextStyle.bold20(
                      color:
                          isDarkMode()
                              ? AppColors.whiteColor
                              : AppColors.black0D0C0C,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color:
                            isDarkMode()
                                ? AppColors.grey2A2A2A
                                : AppColors.greyF6F6F6,
                      ),
                      child: Icon(
                        Icons.close,
                        size: 20.r,
                        color:
                            isDarkMode()
                                ? AppColors.whiteColor
                                : AppColors.black0D0C0C,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Video Player or No Video Message
            Container(
              margin: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(
                  color:
                      isDarkMode()
                          ? AppColors.grey2A2A2A
                          : AppColors.greyEBEBEB,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12.r),
                child:
                    hasValidVideo && _controller != null
                        ? YoutubePlayer(
                          controller: _controller!,
                          showVideoProgressIndicator: true,
                          progressIndicatorColor: AppColors.primaryPurple,
                          progressColors: ProgressBarColors(
                            playedColor: AppColors.primaryPurple,
                            handleColor: AppColors.primaryPurple,
                            backgroundColor:
                                isDarkMode()
                                    ? AppColors.grey2A2A2A
                                    : AppColors.greyEBEBEB,
                          ),
                          onReady: () {
                            setState(() {
                              isPlayerReady = true;
                            });
                          },
                          onEnded: (YoutubeMetaData metaData) {
                            // Handle video end
                          },
                        )
                        : Container(
                          height: 200.h,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color:
                                isDarkMode()
                                    ? AppColors.grey2A2A2A
                                    : AppColors.greyEBEBEB,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.video_library_outlined,
                                  size: 48.r,
                                  color:
                                      isDarkMode()
                                          ? AppColors.grey9B9B9B
                                          : AppColors.grey9B9B9B,
                                ),
                                SizedBox(height: 8.h),
                                Text(
                                  'Tutorial video not available',
                                  style: AppTextStyle.medium16(
                                    color:
                                        isDarkMode()
                                            ? AppColors.grey9B9B9B
                                            : AppColors.grey9B9B9B,
                                  ),
                                ),
                                SizedBox(height: 4.h),
                                Text(
                                  'Please check your internet connection',
                                  style: AppTextStyle.regular14(
                                    color:
                                        isDarkMode()
                                            ? AppColors.grey9B9B9B
                                            : AppColors.grey9B9B9B,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
              ),
            ),

            // Description
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Text(
                hasValidVideo
                    ? 'Watch this tutorial to learn how to use the card scanning feature effectively.'
                    : 'Tutorial video is not available at the moment. Please try again later.',
                style: AppTextStyle.medium16(
                  color:
                      isDarkMode()
                          ? AppColors.greyCCCCCC
                          : AppColors.grey9B9B9B,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            SizedBox(height: 20.h),

            // Done Button
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryPurple,
                    foregroundColor: AppColors.whiteColor,
                    padding: EdgeInsets.symmetric(vertical: 14.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    elevation: 2,
                  ),
                  child: Text(
                    'Done',
                    style: AppTextStyle.medium18(color: AppColors.whiteColor),
                  ),
                ),
              ),
            ),

            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }
}
