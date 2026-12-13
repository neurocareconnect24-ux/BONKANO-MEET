import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:html/parser.dart' show parse;
import 'package:nb_utils/nb_utils.dart';

import '../../components/app_scaffold.dart';
import '../../models/article_model.dart';
import '../../utils/colors.dart';
import 'article_detail_screen.dart';

class AllArticlesScreen extends StatelessWidget {
  final List<ArticleModel> articles;

  const AllArticlesScreen({super.key, required this.articles});

  @override
  Widget build(BuildContext context) {
    return AppScaffoldNew(
      appBartitleText: 'Prévention & Conseils Santé',
      scaffoldBackgroundColor: context.scaffoldBackgroundColor,
      appBarVerticalSize: Get.height * 0.12,
      body: articles.isEmpty
          ? Center(
              child: Text(
                'Aucun article disponible pour le moment.',
                style: secondaryTextStyle(size: 14),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              itemCount: articles.length,
              itemBuilder: (context, index) {
                final article = articles[index];
                final cleanTitle = parse(article.title).body?.text ?? article.title;
                final cleanSummary = parse(article.summary).body?.text ?? article.summary;

                return GestureDetector(
                  onTap: () {
                    Get.to(() => ArticleDetailScreen(article: article));
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: boxDecorationDefault(
                      color: context.cardColor,
                      borderRadius: radius(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                          child: article.imageUrl.isNotEmpty
                              ? Image.network(
                                  article.imageUrl,
                                  width: double.infinity,
                                  height: 170,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    height: 170,
                                    color: appColorPrimary.withValues(alpha: 0.1),
                                    child: const Center(
                                      child: Icon(Icons.health_and_safety, size: 48, color: appColorPrimary),
                                    ),
                                  ),
                                )
                              : Container(
                                  height: 140,
                                  width: double.infinity,
                                  color: appColorPrimary.withValues(alpha: 0.1),
                                  child: const Center(
                                    child: Icon(Icons.health_and_safety, size: 48, color: appColorPrimary),
                                  ),
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cleanTitle,
                                style: boldTextStyle(size: 16),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (cleanSummary.trim().isNotEmpty) ...[
                                6.height,
                                Text(
                                  cleanSummary,
                                  style: secondaryTextStyle(size: 13),
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                              10.height,
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today, size: 13, color: textSecondaryColorGlobal),
                                      6.width,
                                      Text(article.date, style: secondaryTextStyle(size: 12)),
                                    ],
                                  ),
                                  Text(
                                    'Lire la suite →',
                                    style: boldTextStyle(size: 12, color: appColorPrimary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
