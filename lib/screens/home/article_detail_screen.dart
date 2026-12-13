import 'package:flutter/material.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:share_plus/share_plus.dart';
import '../../../components/app_scaffold.dart';
import '../../../models/article_model.dart';
import '../../../utils/colors.dart';
import 'package:html/parser.dart' show parse;

class ArticleDetailScreen extends StatelessWidget {
  final ArticleModel article;

  const ArticleDetailScreen({super.key, required this.article});

  void _shareArticle() {
    final cleanTitle = parse(article.title).body?.text ?? article.title;
    Share.share('$cleanTitle\n\nLire l\'article sur Bonkano : ${article.shareUrl}');
  }

  @override
  Widget build(BuildContext context) {
    String cleanContent = parse(article.content).body?.text ?? article.content;
    
    return AppScaffold(
      appBartitleText: "Prévention Santé",
      actions: [
        IconButton(
          onPressed: _shareArticle,
          icon: const Icon(Icons.share_rounded, color: appColorPrimary),
          tooltip: 'Partager cet article',
        ),
      ],
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (article.imageUrl.isNotEmpty)
              Image.network(
                article.imageUrl,
                width: context.width(),
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: context.width(),
                  height: 200,
                  color: Colors.grey.shade200,
                  child: const Icon(Icons.broken_image, size: 50, color: Colors.grey),
                ),
              )
            else
              Container(
                width: context.width(),
                height: 200,
                color: appColorPrimary.withOpacity(0.1),
                child: const Icon(Icons.health_and_safety, size: 80, color: appColorPrimary),
              ),
            16.height,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(parse(article.title).body?.text ?? article.title, style: boldTextStyle(size: 20)),
                  8.height,
                  Row(
                    children: [
                      Icon(Icons.calendar_today, size: 14, color: textSecondaryColorGlobal),
                      4.width,
                      Text(article.date, style: secondaryTextStyle()),
                      16.width,
                      Icon(Icons.person, size: 14, color: textSecondaryColorGlobal),
                      4.width,
                      Text(article.author, style: secondaryTextStyle()),
                    ],
                  ),
                  16.height,
                  Divider(color: borderColor.withValues(alpha: 0.5)),
                  16.height,
                  // Using Text for content. In a real scenario, use flutter_html or flutter_widget_from_html_core if the content is rich HTML.
                  Text(cleanContent, style: primaryTextStyle(size: 15, height: 1.5)),
                  24.height,
                  AppButton(
                    width: context.width(),
                    height: 48,
                    color: appColorPrimary,
                    shapeBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    onTap: _shareArticle,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.share_rounded, color: Colors.white, size: 18),
                        8.width,
                        Text('Partager cet article', style: boldTextStyle(color: Colors.white, size: 14)),
                      ],
                    ),
                  ),
                  32.height,
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
