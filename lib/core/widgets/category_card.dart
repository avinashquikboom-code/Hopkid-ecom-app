import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../../domain/entities/category.dart';
import '../constants/app_colors.dart';
import '../constants/app_icons.dart';

class CategoryCard extends StatelessWidget {
  final Category category;
  final VoidCallback onTap;

  const CategoryCard({
    super.key,
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = category.imageUrl?.trim();
    final hasImage = imageUrl != null && imageUrl.isNotEmpty;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Color(category.bgColorHex),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 62,
              width: 62,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
              child: hasImage
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, _) => Center(
                        child: Icon(
                          AppIcons.forCategory(category.iconName),
                          color: AppColors.primaryPurple.withValues(alpha: 0.35),
                          size: 24,
                        ),
                      ),
                      errorWidget: (_, _, _) => Center(
                        child: Icon(
                          AppIcons.forCategory(category.iconName),
                          color: AppColors.primaryPurple,
                          size: 26,
                        ),
                      ),
                    )
                  : Center(
                      child: Icon(
                        AppIcons.forCategory(category.iconName),
                        color: AppColors.primaryPurple,
                        size: 26,
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            Text(
              category.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
